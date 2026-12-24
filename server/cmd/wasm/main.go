//go:build js && wasm

// Command wasm exposes the match simulation to the web page for solo play.
package main

import (
	"encoding/json"
	"syscall/js"

	"github.com/Leficullen/lempar-sandal/server/game"
)

// One of the two is running at a time.
var (
	match  *game.Match
	lesson *game.Lesson
	human  int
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
	match, lesson = game.New(cfg, human), nil
	return toJSON(map[string]any{"config": cfg, "you": human, "state": match.Snapshot(nil)})
}

// lsLesson() starts the practice lesson with the caller as player 0.
func newLesson(js.Value, []js.Value) any {
	human = 0
	match, lesson = nil, game.NewLesson()
	return toJSON(map[string]any{"config": lesson.Config(), "you": human, "state": lesson.Snapshot(nil)})
}

// lsSkip() leaves out the current step of the lesson.
func skip(js.Value, []js.Value) any {
	if lesson != nil {
		lesson.Skip()
	}
	return nil
}

// lsStep(inputJSON, ticks) advances the match and returns the new snapshot with
// every event from those ticks. One-shot actions apply to the first tick only.
func step(_ js.Value, args []js.Value) any {
	if match == nil && lesson == nil {
		return ""
	}
	var in game.Input
	if err := json.Unmarshal([]byte(args[0].String()), &in); err != nil {
		in = game.Input{}
	}
	var events []game.Event
	for range min(args[1].Int(), 16) {
		if lesson != nil {
			events = append(events, lesson.Advance(in)...)
		} else {
			events = append(events, match.Step(map[int]game.Input{human: in})...)
		}
		in.Throw, in.Pass, in.Dodge = false, false, false
	}
	if lesson != nil {
		return toJSON(lesson.Snapshot(events))
	}
	return toJSON(match.Snapshot(events))
}

func main() {
	js.Global().Set("lsNew", js.FuncOf(newMatch))
	js.Global().Set("lsLesson", js.FuncOf(newLesson))
	js.Global().Set("lsSkip", js.FuncOf(skip))
	js.Global().Set("lsStep", js.FuncOf(step))
	select {}
}
