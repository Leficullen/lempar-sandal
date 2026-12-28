package room

import (
	"encoding/json"
	"testing"

	"github.com/Leficullen/lempar-sandal/server/game"
)

// fake is a player's connection that remembers what it was sent.
type fake struct {
	id     int
	closed bool
	welc   welcomeMessage
	room   roomMessage
	you    int
	state  *game.Snapshot
	events map[string]int
	errors []string
	said   []sayMessage
}

func (f *fake) Close() { f.closed = true }

func (f *fake) Send(b []byte) {
	var head struct{ T string }
	if err := json.Unmarshal(b, &head); err != nil {
		panic(err)
	}
	switch head.T {
	case "welcome":
		json.Unmarshal(b, &f.welc)
	case "room":
		f.room = roomMessage{}
		json.Unmarshal(b, &f.room)
	case "start":
		var m startMessage
		json.Unmarshal(b, &m)
		f.you, f.state = m.You, &m.State
	case "snapshot":
		var m snapshotMessage
		json.Unmarshal(b, &m)
		f.state = &m.S
		for _, e := range m.S.Events {
			f.events[e.Type]++
		}
	case "say":
		var m sayMessage
		json.Unmarshal(b, &m)
		f.said = append(f.said, m)
	case "error":
		var m errorMessage
		json.Unmarshal(b, &m)
		f.errors = append(f.errors, m.Code)
	}
}

func join(t *testing.T, r *Room, name, token string) *fake {
	t.Helper()
	f := &fake{events: map[string]int{}}
	id, err := r.Join(f, name, token, "")
	if err != nil {
		t.Fatal(err)
	}
	f.id = id
	return f
}

func (f *fake) child(r *Room) *game.Player { return r.match.Players[f.you] }

func TestLobbyBalancesTeamsAndNamesPlayers(t *testing.T) {
	r := New("ABCDE", 3)
	a := join(t, r, "  Budi \x00 ", "")
	b := join(t, r, "Si Anak Yang Namanya Panjang Sekali", "")
	c := join(t, r, "", "")
	got := a.room.Members
	if len(got) != 3 || got[0].Team != 0 || got[1].Team != 1 || got[2].Team != 0 {
		t.Fatalf("teams not balanced: %+v", got)
	}
	if got[0].Name != "Budi" || len([]rune(got[1].Name)) > maxName || got[2].Name != "Anak 3" {
		t.Fatalf("names: %q %q %q", got[0].Name, got[1].Name, got[2].Name)
	}
	if a.room.Host != a.id || b.welc.Code != "ABCDE" || c.welc.Token == "" || c.welc.Token == b.welc.Token {
		t.Fatalf("host or tokens wrong")
	}
}

func TestRoomLimits(t *testing.T) {
	r := New("ABCDE", 3)
	var all []*fake
	for range 6 {
		all = append(all, join(t, r, "", ""))
	}
	if _, err := r.Join(&fake{}, "", "", ""); err != ErrFull {
		t.Fatalf("seventh player in 3 vs 3: %v", err)
	}
	r.Handle(all[1].id, ClientMessage{T: "team", Team: 0})
	r.Handle(all[1].id, ClientMessage{T: "size", Size: 5})
	r.Handle(all[1].id, ClientMessage{T: "start"})
	if want := []string{"teamFull", "notHost", "notHost"}; len(all[1].errors) != 3 ||
		all[1].errors[0] != want[0] || all[1].errors[1] != want[1] || all[1].errors[2] != want[2] {
		t.Fatalf("refusals: %v", all[1].errors)
	}
	r.Handle(all[0].id, ClientMessage{T: "size", Size: 5})
	for range 4 {
		all = append(all, join(t, r, "", ""))
	}
	r.Handle(all[0].id, ClientMessage{T: "size", Size: 3})
	if all[0].room.Size != 5 || all[0].errors[0] != "tooMany" {
		t.Fatalf("shrank a room with too many players: %+v %v", all[0].room, all[0].errors)
	}
}

func TestTwoFriendsPlayAWholeMatch(t *testing.T) {
	r := New("ABCDE", 3)
	a, b := join(t, r, "A", ""), join(t, r, "B", "")
	r.Handle(a.id, ClientMessage{T: "start"})
	if a.you != 0 || b.you != 3 || a.child(r).Bot || b.child(r).Bot || !r.match.Players[1].Bot {
		t.Fatalf("children: a=%d b=%d", a.you, b.you)
	}
	// Both stand still, so their throws are missed and the bots play.
	for i := 0; r.Phase() == PhaseMatch; i++ {
		if i > 200000 {
			t.Fatal("the match never ended")
		}
		r.Handle(a.id, ClientMessage{T: "ping"})
		r.Handle(b.id, ClientMessage{T: "ping"})
		r.Tick()
	}
	if b.room.Phase != PhaseResult || b.events["matchEnd"] != 1 || b.state.Phase != game.PhaseMatchEnd {
		t.Fatalf("result not delivered: %q %v", b.room.Phase, b.events)
	}
	r.Handle(a.id, ClientMessage{T: "lobby"})
	if b.room.Phase != PhaseLobby || b.room.Members[1].Player != -1 {
		t.Fatalf("not back in the lobby: %+v", b.room)
	}
}

func TestOnlyTheHostChoosesTheMap(t *testing.T) {
	r := New("ABCDE", 3)
	a, b := join(t, r, "A", ""), join(t, r, "B", "")
	if a.room.Map != game.Kampung {
		t.Fatalf("a new room plays in %q", a.room.Map)
	}
	r.Handle(b.id, ClientMessage{T: "map", Map: game.School})
	if b.room.Map != game.Kampung || len(b.errors) != 1 || b.errors[0] != "notHost" {
		t.Fatalf("a guest changed the map: %q %v", b.room.Map, b.errors)
	}
	r.Handle(a.id, ClientMessage{T: "map", Map: game.School})
	if b.room.Map != game.School {
		t.Fatalf("the others were not told: %q", b.room.Map)
	}
	r.Handle(a.id, ClientMessage{T: "start"})
	if r.match.Cfg.Map != game.School {
		t.Fatalf("the match is played in %q", r.match.Cfg.Map)
	}
	r.Handle(a.id, ClientMessage{T: "map", Map: game.Kampung})
	if r.place != game.School {
		t.Fatal("the map changed during a match")
	}
	r.SetMap(game.Lounge)
	if r.place != game.Lounge {
		t.Fatalf("the lounge became %q", r.place)
	}
	r.SetMap(game.Beach)
	if r.place != game.Beach {
		t.Fatalf("the beach became %q", r.place)
	}
	r.SetMap("nowhere")
	if r.place != game.Kampung {
		t.Fatalf("an unknown map became %q", r.place)
	}
}

// skipIntro lets a test play at once.
func skipIntro(r *Room) { r.hold = 0 }

func TestANewMatchWaitsForItsOpeningScene(t *testing.T) {
	r := New("ABCDE", 3)
	a := join(t, r, "A", "")
	r.Handle(a.id, ClientMessage{T: "start"})
	r.Handle(a.id, ClientMessage{T: "input", Input: game.Input{Throw: true, Power: 0.6}})
	for range introTicks {
		r.Tick()
	}
	if r.match.Tick != 0 || a.events["throw"] != 0 {
		t.Fatalf("the match ran during the opening scene: tick %d, %v", r.match.Tick, a.events)
	}
	r.Tick()
	if r.match.Tick != 1 || a.events["throw"] != 0 {
		t.Fatalf("after the scene: tick %d, %v", r.match.Tick, a.events)
	}
}

func TestInputMovesYourChildAndOneShotsApplyOnce(t *testing.T) {
	r := New("ABCDE", 3)
	a := join(t, r, "A", "")
	r.Handle(a.id, ClientMessage{T: "start"})
	skipIntro(r)
	r.Handle(a.id, ClientMessage{T: "input", Input: game.Input{Throw: true, Power: 0.6}})
	r.Tick()
	r.Tick()
	if a.events["throw"] != 1 {
		t.Fatalf("throws: %v", a.events)
	}
	b := join(t, r, "B", "") // a second person, to walk: the thrower stands still
	child := b.child(r)
	for r.match.Phase == game.PhaseThrow {
		r.Tick()
	}
	start := child.Z
	r.Handle(b.id, ClientMessage{T: "input", Input: game.Input{MZ: 1}})
	r.Tick()
	if child.Z <= start {
		t.Fatalf("did not walk: %v -> %v", start, child.Z)
	}
	for range staleInput + 1 {
		r.Tick()
	}
	stopped := child.Z
	r.Tick()
	if child.Z != stopped {
		t.Fatal("kept walking after the player went silent")
	}
}

func TestDroppedPlayerIsCoveredByABotAndComesBack(t *testing.T) {
	r := New("ABCDE", 3)
	a, b := join(t, r, "A", ""), join(t, r, "B", "")
	r.Handle(a.id, ClientMessage{T: "start"})
	r.Disconnect(a.id, a)
	if !r.match.Players[0].Bot || b.room.Host != b.id || b.room.Members[0].Online {
		t.Fatalf("bot or host not handed over: %+v", b.room)
	}
	back := join(t, r, "A", a.welc.Token)
	if back.id != a.id || back.you != 0 || back.state == nil || r.match.Players[0].Bot {
		t.Fatalf("did not get the same child back: id=%d you=%d", back.id, back.you)
	}
	if b.room.Host != b.id {
		t.Fatal("host should stay with whoever took over")
	}
	// The old connection closing late must not drop the new one.
	r.Disconnect(a.id, a)
	if r.match.Players[0].Bot {
		t.Fatal("a stale connection dropped the player")
	}
}

func TestNewcomerDuringAMatchTakesOverABot(t *testing.T) {
	r := New("ABCDE", 3)
	a := join(t, r, "A", "")
	r.Handle(a.id, ClientMessage{T: "start"})
	b := join(t, r, "B", "")
	if b.you != 3 || b.state == nil || r.match.Players[3].Bot {
		t.Fatalf("newcomer got %d", b.you)
	}
	r.Handle(b.id, ClientMessage{T: "leave"})
	if !r.match.Players[3].Bot || len(a.room.Members) != 1 {
		t.Fatal("leaving should hand the child to a bot")
	}
}

func TestEmptyRoomExpiresAndTheMatchWaits(t *testing.T) {
	r := New("ABCDE", 3)
	a := join(t, r, "A", "")
	r.Handle(a.id, ClientMessage{T: "start"})
	r.Disconnect(a.id, a)
	before := r.match.Tick
	for range emptyLimit - 1 {
		r.Tick()
	}
	if r.Expired() || r.match.Tick != before {
		t.Fatalf("expired=%v ticks=%d", r.Expired(), r.match.Tick-before)
	}
	r.Tick()
	if !r.Expired() {
		t.Fatal("an empty room should expire")
	}
}

func TestSpareTokenOnlyReclaimsAWaitingChild(t *testing.T) {
	r := New("ABCDE", 3)
	a := join(t, r, "A", "")
	r.Handle(a.id, ClientMessage{T: "start"})
	second := &fake{events: map[string]int{}} // another tab of the same browser
	id, _ := r.Join(second, "A", "", a.welc.Token)
	if id == a.id || a.closed {
		t.Fatal("a second tab pushed the first one out")
	}
	r.Disconnect(a.id, a)
	reopened := &fake{events: map[string]int{}}
	if id, _ = r.Join(reopened, "A", "", a.welc.Token); id != a.id || r.match.Players[0].Bot {
		t.Fatalf("reopened tab got member %d", id)
	}
}

func TestAHiddenTabGetsNoSnapshotsAndCatchesUp(t *testing.T) {
	r := New("ABCDE", 3)
	a, b := join(t, r, "A", ""), join(t, r, "B", "")
	r.Handle(a.id, ClientMessage{T: "start"})
	skipIntro(r)
	play := func(ticks int) {
		for range ticks {
			r.Handle(a.id, ClientMessage{T: "ping"})
			r.Tick()
		}
	}
	play(10 * game.TickRate)
	if b.state.Tick != awayAfter {
		t.Fatalf("still sending to a silent player at tick %d", b.state.Tick)
	}
	r.Handle(b.id, ClientMessage{T: "input"})
	if b.state.Tick != r.match.Tick {
		t.Fatalf("not caught up: tick %d of %d", b.state.Tick, r.match.Tick)
	}
	for r.Phase() == PhaseMatch {
		play(1)
	}
	if b.events["matchEnd"] != 0 || b.room.Phase != PhaseResult {
		t.Fatalf("away player: %v, room %q", b.events, b.room.Phase)
	}
	r.Handle(b.id, ClientMessage{T: "input"})
	if b.events["matchEnd"] != 1 || b.state.Phase != game.PhaseMatchEnd {
		t.Fatalf("never told the match ended: %v", b.events)
	}
}
