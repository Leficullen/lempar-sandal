package room

import "github.com/Leficullen/lempar-sandal/server/game"

// Version of the wire protocol. A page built for another version is asked to
// reload instead of being let in.
const Version = 5

// ClientMessage is anything a browser sends. T names the kind; each kind uses
// only some of the fields.
type ClientMessage struct {
	T     string `json:"t"` // hello, create, join, queue, yes, team, size, map, start, lobby, input, say, leave, ping
	V     int    `json:"v"`
	Name  string `json:"name"`
	Code  string `json:"code"`
	Token string `json:"token"` // this tab's: takes its child back at once
	Spare string `json:"spare"` // remembered by the browser: only if the child is waiting
	Size  int    `json:"size"`
	Map   string `json:"map"`
	Team  int    `json:"team"`
	Look  []int  `json:"look"` // hello: see cleanLook
	Say   int    `json:"say"`  // which of the ready-made phrases
	TS    int64  `json:"ts"`
	Seq   int    `json:"seq"` // input: the sender's own number for it
	game.Input
}

// Member is a person in a room, as shown to the others.
type Member struct {
	ID     int    `json:"id"`
	Name   string `json:"name"`
	Team   int    `json:"team"`
	Player int    `json:"player"` // child on the field, -1 in the lobby
	Online bool   `json:"online"`
	Look   []int  `json:"look,omitempty"` // how they dressed their child
}

// Phases of a room.
const (
	PhaseLobby  = "lobby"
	PhaseMatch  = "match"
	PhaseResult = "result"
)

type welcomeMessage struct {
	T     string `json:"t"`
	ID    int    `json:"id"`
	Token string `json:"token"` // gets the same child back after a dropped connection
	Code  string `json:"code"`
}

type roomMessage struct {
	T       string   `json:"t"`
	Code    string   `json:"code"`
	Size    int      `json:"size"`
	Map     string   `json:"map"`
	Host    int      `json:"host"`
	Phase   string   `json:"phase"`
	Public  bool     `json:"public,omitempty"` // made by the queue: nobody is in charge
	Members []Member `json:"members"`
}

type startMessage struct {
	T      string        `json:"t"`
	Config game.Config   `json:"config"`
	You    int           `json:"you"`
	State  game.Snapshot `json:"state"`
	Intro  float64       `json:"intro"` // seconds of opening scene still to run
}

type snapshotMessage struct {
	T string        `json:"t"`
	S game.Snapshot `json:"s"`
	// Ack is [seq, ticks]: the receiver's input the server is applying and for
	// how many ticks it has, so that their browser knows what S includes.
	Ack *[2]int `json:"ack,omitempty"`
}

// sayMessage is one of the phrases, said by the child on the field.
type sayMessage struct {
	T      string `json:"t"`
	Player int    `json:"player"`
	Say    int    `json:"say"`
}

// queueMessage tells someone waiting for a match how full the next one is.
type queueMessage struct {
	T     string `json:"t"`
	Found int    `json:"found"`
	Need  int    `json:"need"`
	Busy  bool   `json:"busy,omitempty"` // enough people, but no free place on the server
}

// readyMessage asks whether everybody found is still there.
type readyMessage struct {
	T    string  `json:"t"`
	Yes  int     `json:"yes"` // how many have answered
	Need int     `json:"need"`
	Mine bool    `json:"mine"` // whether you have
	Left float64 `json:"left"` // seconds
}

type errorMessage struct {
	T       string `json:"t"`
	Code    string `json:"code"`
	Message string `json:"message"` // shown to the player
}

type pongMessage struct {
	T    string `json:"t"`
	TS   int64  `json:"ts"`
	Late int    `json:"late"` // ms the server's own steps have run late lately
}

// Error is a refusal that can be shown to the player.
type Error struct{ Code, Message string }

func (e Error) Error() string { return e.Message }

// Refusals.
var (
	ErrFull     = Error{"full", "Ruang sudah penuh."}
	ErrTeamFull = Error{"teamFull", "Tim itu sudah penuh."}
	ErrTooMany  = Error{"tooMany", "Pemain terlalu banyak untuk ukuran itu."}
	ErrNotHost  = Error{"notHost", "Hanya tuan rumah yang bisa melakukan itu."}
	ErrNoRoom   = Error{"noRoom", "Ruang tidak ditemukan."}
	ErrBusy     = Error{"busy", "Server sedang penuh, coba lagi nanti."}
	ErrMyRooms  = Error{"myRooms", "Kamu sudah membuat terlalu banyak ruang. Tunggu sebentar."}
	ErrNotReady = Error{"notReady", "Kamu belum menekan SIAP, jadi dikeluarkan dari antrean."}
	ErrVersion  = Error{"version", "Versi game sudah berubah. Muat ulang halaman."}
)
