package room

import "github.com/Leficullen/lempar-sandal/server/game"

// Version of the wire protocol. A page built for another version is asked to
// reload instead of being let in.
const Version = 2

// ClientMessage is anything a browser sends. T names the kind; each kind uses
// only some of the fields.
type ClientMessage struct {
	T     string `json:"t"` // hello, create, join, team, size, start, lobby, input, leave, ping
	V     int    `json:"v"`
	Name  string `json:"name"`
	Code  string `json:"code"`
	Token string `json:"token"` // this tab's: takes its child back at once
	Spare string `json:"spare"` // remembered by the browser: only if the child is waiting
	Size  int    `json:"size"`
	Team  int    `json:"team"`
	TS    int64  `json:"ts"`
	game.Input
}

// Member is a person in a room, as shown to the others.
type Member struct {
	ID     int    `json:"id"`
	Name   string `json:"name"`
	Team   int    `json:"team"`
	Player int    `json:"player"` // child on the field, -1 in the lobby
	Online bool   `json:"online"`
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
	Host    int      `json:"host"`
	Phase   string   `json:"phase"`
	Members []Member `json:"members"`
}

type startMessage struct {
	T      string        `json:"t"`
	Config game.Config   `json:"config"`
	You    int           `json:"you"`
	State  game.Snapshot `json:"state"`
}

type snapshotMessage struct {
	T string        `json:"t"`
	S game.Snapshot `json:"s"`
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
	ErrVersion  = Error{"version", "Versi game sudah berubah. Muat ulang halaman."}
)
