extends RefCounted
## What a player can choose for their own child: hair, skin and shorts, kept
## and sent as three numbers. The server only checks that they are in range
## (lookChoices in room.go), so the order here must not change.

## The hair on the model, and what the choice is called. The first four are a
## boy's, the others a girl's.
const HAIRS := [["crop", "PENDEK"], ["spike", "JABRIK"], ["side", "JAMBUL"], ["peci", "PECI"],
	["pony", "CEPOL"], ["bob", "BOB"], ["twin", "KEPANG"], ["jilbab", "JILBAB"]]
const BOYS := 4
## How light the skin is, against the model's own.
const SKINS := [1.10, 1.02, 0.94, 0.86, 0.76]
const SKIN_SWATCH := Color("d8976a")  # as the model's looks on the field
const SHORTS := [Color("fff5de"), Color("3c5488"), Color("8a6a46"), Color("a8434a"), Color("4a4a52"),
	Color("e8d9b0"), Color("4f7a5c"), Color("7a5a96")]
const DEFAULT := [0, 1, 1]


## Three whole numbers in range, whatever was stored or sent; else [].
static func clean(value: Variant) -> Array:
	if not value is Array or value.size() != 3:
		return []
	var out := []
	for i in 3:
		var most: int = [HAIRS.size(), SKINS.size(), SHORTS.size()][i]
		if typeof(value[i]) not in [TYPE_INT, TYPE_FLOAT] or value[i] < 0 or value[i] >= most:
			return []
		out.append(int(value[i]))
	return out


## The same as one of Kid.LOOKS.
static func dress(chosen: Array) -> Dictionary:
	var hair: String = HAIRS[chosen[0]][0]
	return {"hair": hair, "face": "boy" if chosen[0] < BOYS else "girl", "skin": SKINS[chosen[1]],
		"shorts": SHORTS[chosen[2]], "size": 1.0, "chosen": true, "jilbab": hair == "jilbab"}
