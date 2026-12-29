extends RefCounted
## What a player can choose for their own child: hair, skin, shorts and the
## sandal they throw, kept and sent as four numbers. The server only checks that they are in range
## (lookChoices in room.go), so the order here must not change.

const Props := preload("res://scripts/art/props.gd")

## The hair on the model, and what the choice is called. New ones go at the end.
const HAIRS := [["crop", "PENDEK"], ["spike", "MULLET"], ["side", "JAMBUL"], ["peci", "PECI"],
	["pony", "CEPOL"], ["bob", "BOB"], ["twin", "KEPANG"], ["jilbab", "JILBAB"], ["slick", "KLIMIS"],
	["straight", "LURUS"], ["curly", "KERITING"], ["buzz", "CEPAK"]]
## Which of HAIRS are a boy's; the others are a girl's.
const BOY_HAIRS := [0, 1, 2, 3, 8, 11]
## How light the skin is, against the model's own.
const SKINS := [1.10, 1.02, 0.94, 0.86, 0.76]
const SKIN_SWATCH := Color("d8976a")  # as the model's looks on the field
const SHORTS := [Color("fff5de"), Color("3c5488"), Color("8a6a46"), Color("a8434a"), Color("4a4a52"),
	Color("e8d9b0"), Color("4f7a5c"), Color("7a5a96")]
## The sandal: foam, sole, straps, and the pattern pressed into it. None is cream
## like the three of the stack, so that nobody mistakes one for the other, and
## none brown like the ground, where it could not be found. The first is thrown by everyone who has not chosen.
const SANDALS := [[Color("ffd23f"), Color("e2a51c"), Color("d5352c"), "garis"],
	[Color("9fd0f2"), Color("2f6fd1"), Color("2f6fd1"), "ombak"], [Color("b5dd8c"), Color("3d9a52"), Color("2f7a40"), "wajik"],
	[Color("d8432f"), Color("8f2a20"), Color("2b2430"), "titik"], [Color("38424f"), Color("222831"), Color("f2872e"), "wajik"],
	[Color("f3a6bd"), Color("d9688c"), Color("fff6e2"), "titik"], [Color("5fb7b0"), Color("2f7d78"), Color("fff6e2"), "ombak"],
	[Color("8d63b8"), Color("5a3a80"), Color("ffd23f"), "garis"]]
const DEFAULT := [0, 1, 1, 0]


## Four whole numbers in range, whatever was stored or sent; else [].
static func clean(value: Variant) -> Array:
	if not value is Array or value.size() != DEFAULT.size():
		return []
	var out := []
	for i in DEFAULT.size():
		var most: int = [HAIRS.size(), SKINS.size(), SHORTS.size(), SANDALS.size()][i]
		if typeof(value[i]) not in [TYPE_INT, TYPE_FLOAT] or value[i] < 0 or value[i] >= most:
			return []
		out.append(int(value[i]))
	return out


## Which of SANDALS someone dressed like this throws.
static func sandal_of(look: Array) -> int:
	return 0 if look.is_empty() else look[3]


## Builds one of SANDALS.
static func make_sandal(parent: Node, which: int) -> MeshInstance3D:
	var one: Array = SANDALS[which]
	return Props.sandal(parent, one[0], one[1], one[2], one[3])


## The same as one of Kid.LOOKS.
static func dress(chosen: Array) -> Dictionary:
	var hair: String = HAIRS[chosen[0]][0]
	return {"hair": hair, "face": "boy" if int(chosen[0]) in BOY_HAIRS else "girl", "skin": SKINS[chosen[1]],
		"shorts": SHORTS[chosen[2]], "size": 1.0, "chosen": true, "jilbab": hair == "jilbab"}
