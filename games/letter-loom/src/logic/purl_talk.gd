class_name PurlTalk
extends RefCounted
## What Purl says (2026-11-29): short bubbles that react to the words the player makes. Pure and
## tested. A pick is a plain number (the caller's counter), so the lines rotate and never depend on
## chance. An empty text means Purl keeps quiet: not every word deserves a comment.

## One list per family of Collections (same order as PuzzleGen.THEMES).
static var FAMILY := [
	[Tr.k("So fluffy!"), Tr.k("A new friend!"), Tr.k("Can we keep it?")],
	[Tr.k("Yum!"), Tr.k("I'm hungry now!"), Tr.k("Smells good!")],
	[Tr.k("How pretty!"), Tr.k("Fresh air!"), Tr.k("Let it grow!")],
	[Tr.k("Are we there yet?"), Tr.k("Pack my bag!"), Tr.k("Off we go!")],
	[Tr.k("Brrr... or phew?"), Tr.k("Look at the sky!"), Tr.k("Cosy in here!")],
	[Tr.k("La la la!"), Tr.k("I know that tune!"), Tr.k("Encore!")],
	[Tr.k("Home sweet home!"), Tr.k("So cosy!"), Tr.k("Come on in!")],
	[Tr.k("Very stylish!"), Tr.k("Does it fit me?"), Tr.k("How elegant!")],
	[Tr.k("Splash!"), Tr.k("I smell the sea!"), Tr.k("Ahoy!")],
	[Tr.k("Go team!"), Tr.k("What a play!"), Tr.k("Bravo!")],
	[Tr.k("Busy busy!"), Tr.k("Well made!"), Tr.k("Teamwork!")],
	[Tr.k("That's lovely!"), Tr.k("I feel it too!"), Tr.k("Big hug!")],
]
static var ALMOST := [Tr.k("One more row!"), Tr.k("So close!"), Tr.k("Just one left!")]
static var PERFECT := [Tr.k("Perfect!"), Tr.k("Flawless!"), Tr.k("Spot on!")]
static var LONELY := [Tr.k("Try a column!"), Tr.k("I believe in you!"), Tr.k("Take your time!")]


static func for_word(word: String, pick: int) -> String:
	var f := Collections.family_of(word)
	return "" if f < 0 or f >= FAMILY.size() else line(FAMILY[f], pick)


static func line(lines: Array, pick: int) -> String:
	return lines[posmod(pick, lines.size())]
