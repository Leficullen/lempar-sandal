// Package room runs the lobby and the online match for a group of friends.
package room

import (
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"fmt"
	mrand "math/rand/v2"
	"slices"
	"strings"
	"time"
	"unicode"

	"github.com/Leficullen/lempar-sandal/server/game"
)

const (
	emptyLimit = 2 * 60 * game.TickRate // an empty room closes after two minutes
	staleInput = game.TickRate / 2      // a silent player's child stops walking
	awayAfter  = 2 * game.TickRate      // no snapshots for someone silent this long
	maxName    = 12
	// introTicks is how long a new match waits while the browsers show its
	// opening scene, so that nobody throws before everyone can see.
	introTicks = 4 * game.TickRate
	phrases    = 6                  // that can be said
	sayEvery   = game.TickRate      // one phrase a second
	resultTime = 60 * game.TickRate // a match from the queue closes this long after its end
)

// What a child can look like: hair, skin, shorts and the sandal they throw, as
// the client numbers them.
var lookChoices = [4]int{12, 5, 8, 8}

// Conn is one player's connection. Send must not block.
type Conn interface {
	Send([]byte)
	Close()
}

type member struct {
	Member
	token string
	conn  Conn // nil while dropped

	held              game.Input // latest movement, aim and interact
	throw, pass, once bool       // one-shot actions waiting for the next tick
	grab              bool
	power             float64
	seq, ran          int // the latest input's number, and ticks it was applied
	age               int // ticks since the last input
	quiet             int // ticks since any message
	hush              int // ticks until they may say something again
}

// Room holds the people, and the match while there is one. It is not safe for
// concurrent use: Hub gives each room one goroutine.
type Room struct {
	Code    string
	size    int
	place   string    // the map: see game.MapName
	members []*member // in the order they joined
	nextID  int
	host    int
	match   *game.Match
	hold    int  // ticks left of the opening scene
	empty   int  // ticks with nobody connected
	public  bool // made by the queue: no host, no newcomers
	over    int  // ticks since a public match ended

	late, lateBefore, lateSteps int // worst late step, this second and last
}

// Lagged notes how late a step ran. Pings report the worst of the last second or
// two, so that players can tell a slow server from a slow connection.
func (r *Room) Lagged(by time.Duration) {
	r.late = max(r.late, int(by.Milliseconds()))
	if r.lateSteps++; r.lateSteps >= game.TickRate {
		r.lateBefore, r.late, r.lateSteps = r.late, 0, 0
	}
}

// New makes an empty room. A size other than 5 or 7 means 3 a side.
func New(code string, size int) *Room {
	return &Room{Code: code, size: game.DefaultConfig(size).TeamSize, place: game.Kampung, host: -1}
}

// SetMap chooses where the room plays; an unknown name means the kampung.
func (r *Room) SetMap(name string) { r.place = game.MapName(name) }

// Phase reports whether the room is in the lobby, in a match or showing results.
func (r *Room) Phase() string {
	switch {
	case r.match == nil:
		return PhaseLobby
	case r.match.Phase == game.PhaseMatchEnd:
		return PhaseResult
	}
	return PhaseMatch
}

// Join adds a player, or gives a dropped one their child back when a token
// matches. token is the joining tab's own and wins over its old connection;
// spare is one the browser kept from a closed tab, and never pushes out a
// player who is still connected. During a match a newcomer takes over a bot.
// look is how a newcomer wants their child, if they chose: see cleanLook.
func (r *Room) Join(conn Conn, name, token, spare string, look ...int) (int, error) {
	m := r.byToken(token)
	if old := r.byToken(spare); m == nil && old != nil && !old.Online {
		m = old
	}
	if m != nil {
		if m.conn != nil && m.conn != conn {
			m.conn.Close()
		}
		m.conn, m.Online, m.held, m.quiet = conn, true, game.Input{}, 0
		m.seq, m.ran = 0, 0
		if r.match != nil && m.Player >= 0 {
			r.match.SetBot(m.Player, false)
		}
		r.greet(m)
		return m.ID, nil
	}
	if r.public && r.match != nil {
		return -1, ErrNoRoom // its code is nobody else's business
	}
	if len(r.members) >= 2*r.size {
		return -1, ErrFull
	}
	m = &member{Member: Member{ID: r.nextID, Name: cleanName(name, r.nextID), Player: -1, Online: true,
		Look: cleanLook(look)},
		token: newToken(), conn: conn}
	r.nextID++
	if r.count(1) < r.count(0) {
		m.Team = 1
	}
	if r.Phase() == PhaseMatch {
		m.Player = r.freeChild(m.Team)
		r.match.SetBot(m.Player, false)
	}
	r.members = append(r.members, m)
	r.greet(m)
	return m.ID, nil
}

func (r *Room) greet(m *member) {
	send(m, welcomeMessage{"welcome", m.ID, m.token, r.Code})
	r.fixHost()
	r.broadcastRoom()
	if r.match != nil && m.Player >= 0 {
		r.sendStart(m)
	}
}

// Handle applies a message from member id. Refusals are sent back to them.
func (r *Room) Handle(id int, msg ClientMessage) {
	m := r.byID(id)
	if m == nil {
		return
	}
	if m.quiet > awayAfter {
		r.catchUp(m)
	}
	m.quiet = 0
	var err error
	switch msg.T {
	case "team", "size", "map", "start", "lobby":
		if r.public {
			return // the queue has settled all of that
		}
	}
	switch msg.T {
	case "say":
		r.say(m, msg.Say)
	case "input":
		r.input(m, msg.Seq, msg.Input)
	case "team":
		err = r.setTeam(m, msg.Team)
	case "size":
		err = r.setSize(m, msg.Size)
	case "map":
		err = r.setMap(m, msg.Map)
	case "start":
		err = r.start(m)
	case "lobby":
		err = r.backToLobby(m)
	case "leave":
		r.remove(m)
		// Leaving on purpose frees the room at once; a dropped connection or
		// a reload gets two minutes to come back.
		if len(r.members) == 0 {
			r.empty = emptyLimit
		}
	case "ping":
		send(m, pongMessage{"pong", msg.TS, max(r.late, r.lateBefore)})
	}
	if e, ok := err.(Error); ok {
		send(m, errorMessage{"error", e.Code, e.Message})
	}
}

// Disconnect notes that a connection closed. In a match the player's child is
// kept for them and played by a bot; in the lobby they are simply gone.
func (r *Room) Disconnect(id int, conn Conn) {
	m := r.byID(id)
	if m == nil || m.conn != conn { // a newer connection has taken over
		return
	}
	if r.match == nil {
		r.remove(m)
		return
	}
	m.conn, m.Online = nil, false
	r.match.SetBot(m.Player, true)
	r.fixHost()
	r.broadcastRoom()
}

// Tick advances the room by one step. The match waits while nobody is connected.
func (r *Room) Tick() {
	if !slices.ContainsFunc(r.members, func(m *member) bool { return m.Online }) {
		r.empty++
		return
	}
	r.empty = 0
	for _, m := range r.members {
		m.quiet++
		m.hush = max(m.hush-1, 0)
	}
	if r.Phase() != PhaseMatch {
		if r.public && r.match != nil {
			r.over++
		}
		return
	}
	if r.hold > 0 {
		r.hold--
		for _, m := range r.members { // nothing pressed early counts
			m.throw, m.pass, m.once, m.grab = false, false, false, false
		}
		return
	}
	inputs := map[int]game.Input{}
	for _, m := range r.members {
		if m.Player < 0 || !m.Online {
			continue
		}
		in := m.held
		if m.age++; m.age > staleInput {
			in = game.Input{Aim: in.Aim}
		}
		in.Throw, in.Pass, in.Dodge, in.Grab = m.throw, m.pass, m.once, m.grab
		if m.throw {
			in.Power = m.power
		}
		m.throw, m.pass, m.once, m.grab = false, false, false, false
		inputs[m.Player] = in
		m.ran++
	}
	events := r.match.Step(inputs)
	r.sendSnapshot(r.match.Snapshot(events))
	if r.Phase() == PhaseResult {
		r.broadcastRoom()
	}
}

// Expired reports that the room has been empty long enough to be dropped, or was
// for one match that is over.
func (r *Room) Expired() bool { return r.empty >= emptyLimit || r.over >= resultTime }

// say shows everyone one of the ready-made phrases over the child of m. There is
// no free text, so there is nothing to moderate.
func (r *Room) say(m *member, phrase int) {
	if r.match == nil || m.Player < 0 || phrase < 0 || phrase >= phrases || m.hush > 0 {
		return
	}
	m.hush = sayEvery
	r.broadcast(sayMessage{"say", m.Player, phrase})
}

func (r *Room) input(m *member, seq int, in game.Input) {
	if r.match == nil {
		return
	}
	m.throw = m.throw || in.Throw
	m.pass = m.pass || in.Pass
	m.once = m.once || in.Dodge
	m.grab = m.grab || in.Grab
	if in.Throw {
		m.power = in.Power
	}
	m.held, m.age = in, 0
	if seq != m.seq {
		m.seq, m.ran = seq, 0
	}
}

func (r *Room) setTeam(m *member, team int) error {
	if r.match != nil || (team != 0 && team != 1) || team == m.Team {
		return nil
	}
	if r.count(team) >= r.size {
		return ErrTeamFull
	}
	m.Team = team
	r.broadcastRoom()
	return nil
}

func (r *Room) setSize(m *member, size int) error {
	if r.match != nil || (size != 3 && size != 5 && size != 7) {
		return nil
	}
	if m.ID != r.host {
		return ErrNotHost
	}
	if r.count(0) > size || r.count(1) > size {
		return ErrTooMany
	}
	r.size = size
	r.broadcastRoom()
	return nil
}

func (r *Room) setMap(m *member, name string) error {
	if r.match != nil {
		return nil
	}
	if m.ID != r.host {
		return ErrNotHost
	}
	r.SetMap(name)
	r.broadcastRoom()
	return nil
}

func (r *Room) start(host *member) error {
	if r.Phase() == PhaseMatch {
		return nil
	}
	if host.ID != r.host {
		return ErrNotHost
	}
	r.dropOffline()
	r.begin()
	return nil
}

// begin starts a match with everyone in the room.
func (r *Room) begin() {
	cfg := game.MapConfig(r.size, r.place)
	cfg.Seed = uint64(mrand.Uint32())
	var humans []int
	next := [2]int{0, r.size}
	for _, m := range r.members {
		m.Player = next[m.Team]
		next[m.Team]++
		m.held, m.throw, m.pass, m.once, m.grab = game.Input{}, false, false, false, false
		m.seq, m.ran = 0, 0
		humans = append(humans, m.Player)
	}
	r.match = game.New(cfg, humans...)
	r.hold = introTicks
	r.broadcastRoom()
	for _, m := range r.members {
		r.sendStart(m)
	}
}

func (r *Room) backToLobby(m *member) error {
	if r.Phase() != PhaseResult {
		return nil
	}
	if m.ID != r.host {
		return ErrNotHost
	}
	r.match = nil
	r.dropOffline()
	for _, m := range r.members {
		m.Player = -1
	}
	r.broadcastRoom()
	return nil
}

// sendSnapshot skips the silent. A hidden browser tab stops running the game
// but still receives, until its buffer overflows and messages are lost.
func (r *Room) sendSnapshot(s game.Snapshot) {
	b := encode(snapshotMessage{T: "snapshot", S: s.Compact()})
	for _, m := range r.members {
		if m.conn != nil && m.quiet <= awayAfter {
			m.conn.Send(withAck(b, m.seq, m.ran))
		}
	}
}

// withAck adds to an encoded snapshot the one thing that differs per member, so
// that the rest is encoded only once. It copies, as Send keeps the bytes.
func withAck(snapshot []byte, seq, ran int) []byte {
	n := len(snapshot) - 1 // without the closing brace
	return fmt.Appendf(snapshot[:n:n], `,"ack":[%d,%d]}`, seq, ran)
}

// catchUp brings back someone who was away. What happened meanwhile is skipped,
// except that the match ended.
func (r *Room) catchUp(m *member) {
	if r.match == nil || m.Player < 0 {
		return
	}
	var events []game.Event
	if r.match.Phase == game.PhaseMatchEnd {
		events = []game.Event{{Type: "matchEnd", Player: -1}}
	}
	send(m, snapshotMessage{"snapshot", r.match.Snapshot(events).Compact(), &[2]int{m.seq, m.ran}})
}

func (r *Room) sendStart(m *member) {
	send(m, startMessage{"start", r.match.Cfg, m.Player, r.match.Snapshot(nil).Compact(),
		float64(r.hold) / game.TickRate})
}

func (r *Room) remove(m *member) {
	if r.match != nil && m.Player >= 0 {
		r.match.SetBot(m.Player, true)
	}
	r.members = slices.DeleteFunc(r.members, func(o *member) bool { return o == m })
	r.fixHost()
	r.broadcastRoom()
}

func (r *Room) dropOffline() {
	r.members = slices.DeleteFunc(r.members, func(m *member) bool { return !m.Online })
	r.fixHost()
}

// fixHost keeps the host while they are connected, then passes the job to
// whoever has been in the room longest.
func (r *Room) fixHost() {
	if r.public {
		return // and host stays at -1
	}
	if m := r.byID(r.host); m != nil && m.Online {
		return
	}
	for _, m := range r.members {
		if m.Online {
			r.host = m.ID
			return
		}
	}
}

func (r *Room) byID(id int) *member {
	for _, m := range r.members {
		if m.ID == id {
			return m
		}
	}
	return nil
}

func (r *Room) byToken(token string) *member {
	for _, m := range r.members {
		if token != "" && m.token == token {
			return m
		}
	}
	return nil
}

func (r *Room) count(team int) int {
	n := 0
	for _, m := range r.members {
		if m.Team == team {
			n++
		}
	}
	return n
}

// freeChild returns a child of the team that no member holds. Join has checked
// that the room has space, and teams are filled evenly.
func (r *Room) freeChild(team int) int {
	for id := team * r.size; id < (team+1)*r.size; id++ {
		if !slices.ContainsFunc(r.members, func(m *member) bool { return m.Player == id }) {
			return id
		}
	}
	return -1
}

func (r *Room) broadcastRoom() {
	list := make([]Member, len(r.members))
	for i, m := range r.members {
		list[i] = m.Member
	}
	r.broadcast(roomMessage{"room", r.Code, r.size, r.place, r.host, r.Phase(), r.public, list})
}

func (r *Room) broadcast(msg any) {
	b := encode(msg)
	for _, m := range r.members {
		if m.conn != nil {
			m.conn.Send(b)
		}
	}
}

func send(m *member, msg any) {
	if m.conn != nil {
		m.conn.Send(encode(msg))
	}
}

// encode cannot fail: the messages hold only plain data, and the simulation
// keeps its numbers finite.
func encode(msg any) []byte {
	b, _ := json.Marshal(msg)
	return b
}

func newToken() string {
	b := make([]byte, 16)
	rand.Read(b)
	return hex.EncodeToString(b)
}

// cleanName keeps a short, printable nickname.
func cleanName(name string, id int) string {
	name = strings.Map(func(c rune) rune {
		if unicode.IsPrint(c) {
			return c
		}
		return -1
	}, name)
	out := []rune(strings.Join(strings.Fields(name), " "))
	if len(out) > maxName {
		out = out[:maxName]
	}
	if len(out) == 0 {
		return fmt.Sprintf("Anak %d", id+1)
	}
	return strings.TrimSpace(string(out))
}

// cleanLook keeps a look the client can draw, or none at all, which leaves the
// child as its place in the team has it.
func cleanLook(look []int) []int {
	if len(look) != len(lookChoices) {
		return nil
	}
	for i, n := range look {
		if n < 0 || n >= lookChoices[i] {
			return nil
		}
	}
	return look
}
