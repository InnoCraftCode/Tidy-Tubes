class_name SeedRng
extends RefCounted
## Small deterministic generator (Park-Miller "minstd"). The daily puzzle must be the same on
## every phone and in every future build, so it never uses Godot's own RNG, whose sequence may
## change between engine versions. NEVER change this formula: old levels and dailies would change.

const M := 2147483647

var s := 1


func _init(seed_value: int) -> void:
	s = posmod(seed_value, M - 1) + 1


func next() -> int:
	s = (s * 48271) % M
	return s


## 0 <= result < n
func below(n: int) -> int:
	return next() % n
