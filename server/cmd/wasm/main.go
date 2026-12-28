//go:build js && wasm

// Command wasm exposes the match simulation to the web page: it runs solo play,
// and online it predicts where one's own child is.
package main

import (
	"encoding/json"
	"syscall/js"

	"github.com/Leficullen/lempar-sandal/server/game"
)

// lone is something one player does alone, with no clock and no score: the
// practice lesson or the training field.
type lone interface {
	Advance(game.Input) []game.Event
	Snapshot([]game.Event) game.Snapshot
	Config() game.Config
	Skip()
}

// One of the two is running at a time.
var (
	match  *game.Match
	lesson lone
	human  int
)

func toJSON(v any) string {
	b, err := json.Marshal(v)
	if err != nil {
		return ""
	}
	return string(b)
}

// lsNew(teamSize, seed, map, botLevel) starts a match with the caller as player 0.
func newMatch(_ js.Value, args []js.Value) any {
	cfg := game.MapConfig(args[0].Int(), args[2].String())
	cfg.Seed = uint64(args[1].Int())
	if len(args) > 3 {
		cfg.BotLevel = args[3].String()
	}
	human = 0
	match, lesson = game.New(cfg, human), nil
	return toJSON(map[string]any{"config": cfg, "you": human, "state": match.Snapshot(nil)})
}

// lsLesson() starts the practice lesson with the caller as player 0.
func newLesson(js.Value, []js.Value) any {
	return alone(game.NewLesson())
}

// lsPractice(drill, pace, seed) opens the training field.
func newPractice(_ js.Value, args []js.Value) any {
	return alone(game.NewPractice(args[0].String(), args[1].Int(), uint64(args[2].Int())))
}

func alone(what lone) any {
	human = 0
	match, lesson = nil, what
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

// Online only: your own child, ahead of the server.
var (
	guess *game.Predictor
	child int
)

// lsPredictStart(startMessage, you) begins predicting for a match, given the
// server's message that started it.
func predictStart(_ js.Value, args []js.Value) any {
	guess = nil
	var msg struct{ Config game.Config }
	if json.Unmarshal([]byte(args[0].String()), &msg) != nil {
		return false
	}
	guess, child = game.NewPredictor(msg.Config), args[1].Int()
	return true
}

// lsPredictCorrect(snapshotMessage) takes the server's latest word.
func predictCorrect(_ js.Value, args []js.Value) any {
	var msg struct {
		S   game.Snapshot
		Ack [2]int
	}
	if guess == nil || json.Unmarshal([]byte(args[0].String()), &msg) != nil || child >= len(msg.S.Players) {
		return nil
	}
	guess.Correct(game.Correction{Phase: msg.S.Phase, Tick: msg.S.Tick, AttackTeam: msg.S.AttackTeam, Holder: msg.S.Sandal.Holder,
		You: *msg.S.Players[child], Seq: msg.Ack[0], Ran: msg.Ack[1]})
	return nil
}

// lsPredictInput(inputJSON, ticks) notes what is being done and returns the
// number to send it to the server with.
func predictInput(_ js.Value, args []js.Value) any {
	var in game.Input
	if guess == nil || json.Unmarshal([]byte(args[0].String()), &in) != nil {
		return 0
	}
	return guess.Record(in, args[1].Int())
}

// lsPredictDraw(part, seconds) returns your child as it should be drawn, or ""
// before the server has been heard from.
func predictDraw(_ js.Value, args []js.Value) any {
	if guess == nil {
		return ""
	}
	p, ok := guess.Draw(args[0].Float(), args[1].Float())
	if !ok {
		return ""
	}
	return toJSON(p)
}

func main() {
	js.Global().Set("lsPredictStart", js.FuncOf(predictStart))
	js.Global().Set("lsPredictCorrect", js.FuncOf(predictCorrect))
	js.Global().Set("lsPredictInput", js.FuncOf(predictInput))
	js.Global().Set("lsPredictDraw", js.FuncOf(predictDraw))
	js.Global().Set("lsNew", js.FuncOf(newMatch))
	js.Global().Set("lsLesson", js.FuncOf(newLesson))
	js.Global().Set("lsPractice", js.FuncOf(newPractice))
	js.Global().Set("lsSkip", js.FuncOf(skip))
	js.Global().Set("lsStep", js.FuncOf(step))
	select {}
}
