//go:build js && wasm

// Command wasm exposes the match simulation to the web page for solo play.
package main

import (
	"encoding/json"
	"syscall/js"

	"github.com/Leficullen/lempar-sandal/server/game"
)

var (
	match *game.Match
	human int
)

func toJSON(v any) string {
	b, err := json.Marshal(v)
	if err != nil {
		return ""
	}
	return string(b)
}

// lsNew(teamSize, seed) starts a match with the caller as player 0.
func newMatch(_ js.Value, args []js.Value) any {
	cfg := game.DefaultConfig(args[0].Int())
	cfg.Seed = uint64(args[1].Int())
	human = 0
	match = game.New(cfg, human)
	return toJSON(map[string]any{"config": cfg, "you": human, "state": match.Snapshot(nil)})
}

// lsStep(inputJSON, ticks) advances the match and returns the new snapshot with
// every event from those ticks. One-shot actions apply to the first tick only.
func step(_ js.Value, args []js.Value) any {
	if match == nil {
		return ""
	}
	var in game.Input
	if err := json.Unmarshal([]byte(args[0].String()), &in); err != nil {
		in = game.Input{}
	}
	var events []game.Event
	for range min(args[1].Int(), 8) {
		events = append(events, match.Step(map[int]game.Input{human: in})...)
		in.Throw, in.Pass, in.Dodge = false, false, false
	}
	return toJSON(match.Snapshot(events))
}

func main() {
	js.Global().Set("lsNew", js.FuncOf(newMatch))
	js.Global().Set("lsStep", js.FuncOf(step))
	select {}
}
