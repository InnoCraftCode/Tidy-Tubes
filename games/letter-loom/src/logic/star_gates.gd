class_name StarGates
extends RefCounted
## Star gates (owner, 2026-11-26: "every chapter needs a minimum of stars to unlock"). Chapter c
## (levels 10c+1 .. 10c+10, 0-based) opens with c * PER_CHAPTER stars in total, i.e. 1.8 stars per
## level played so far out of 3. A closed gate can also be opened for good with coins or a
## rewarded video, so a player is never stuck. Pure and tested.

const LEVELS := 10               ## levels per chapter
const PER_CHAPTER := 18          ## stars needed per chapter already behind
const PRICE := 120               ## coins to open a gate without the stars


static func chapter_of(level: int) -> int:
	return maxi(0, (level - 1) / LEVELS)


static func first_level(chapter: int) -> int:
	return chapter * LEVELS + 1


static func need(chapter: int) -> int:
	return maxi(0, chapter) * PER_CHAPTER


## Open when it is the first chapter, the stars are there, it was bought, or the player already
## won a level inside it (a gate never locks progress made before it existed).
static func is_open(chapter: int, total_stars: int, opened: Dictionary, unlocked: int) -> bool:
	if chapter <= 0 or total_stars >= need(chapter) or opened.has(str(chapter)):
		return true
	return first_level(chapter) < unlocked


## Stars still missing to open a chapter (0 when it is open by stars).
static func missing(chapter: int, total_stars: int) -> int:
	return maxi(0, need(chapter) - total_stars)
