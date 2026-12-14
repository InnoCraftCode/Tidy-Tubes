class_name PurlTalk
extends RefCounted
## What Purl says (2026-11-29): short bubbles that react to the words the player makes. Pure and
## tested. A pick is a plain number (the caller's counter), so the lines rotate and never depend on
## chance. An empty text means Purl keeps quiet: not every word deserves a comment.

## One list per family of Collections (same order as PuzzleGen.THEMES).
const FAMILY := [
	["So fluffy!", "A new friend!", "Can we keep it?"],
	["Yum!", "I'm hungry now!", "Smells good!"],
	["How pretty!", "Fresh air!", "Let it grow!"],
	["Are we there yet?", "Pack my bag!", "Off we go!"],
	["Brrr... or phew?", "Look at the sky!", "Cosy in here!"],
	["La la la!", "I know that tune!", "Encore!"],
	["Home sweet home!", "So cosy!", "Come on in!"],
	["Very stylish!", "Does it fit me?", "How elegant!"],
	["Splash!", "I smell the sea!", "Ahoy!"],
	["Go team!", "What a play!", "Bravo!"],
	["Busy busy!", "Well made!", "Teamwork!"],
	["That's lovely!", "I feel it too!", "Big hug!"],
]
const ALMOST := ["One more row!", "So close!", "Just one left!"]
const PERFECT := ["Perfect!", "Flawless!", "Spot on!"]
const LONELY := ["Try a column!", "I believe in you!", "Take your time!"]


static func for_word(word: String, pick: int) -> String:
	var f := Collections.family_of(word)
	return "" if f < 0 or f >= FAMILY.size() else line(FAMILY[f], pick)


static func line(lines: Array, pick: int) -> String:
	return lines[posmod(pick, lines.size())]
