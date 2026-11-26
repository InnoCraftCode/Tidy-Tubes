class_name OfflineRewards
extends RefCounted
## Owner's decision of 2026-11-25 ("option 1 + 2", every game): players offline see no ads, so
## rewards need a connection, but play never does.
## 1. Coins earned offline are not lost: they wait in a pending purse, paid as soon as the game
##    is online again. Free reward claims (the tapestry) wait for a connection.
## 2. After REMIND_EVERY levels won in a row offline, one friendly card (dismissible) says so.
## Pure functions over a small state dictionary {coins, pending, offline_levels}; Game applies them.

const REMIND_EVERY := 10


## Coins earned now: straight into the purse online, into the pending purse offline.
static func earn(state: Dictionary, amount: int, online: bool) -> void:
	if amount <= 0:
		return
	if online:
		state["coins"] += amount
	else:
		state["pending"] += amount


## The game is online again: the pending coins arrive. Returns how many.
static func collect(state: Dictionary) -> int:
	var amount: int = state["pending"]
	state["coins"] += amount
	state["pending"] = 0
	state["offline_levels"] = 0
	return amount


## A level won; true when the reminder card is due after it.
static func level_won(state: Dictionary, online: bool) -> bool:
	if online:
		state["offline_levels"] = 0
		return false
	state["offline_levels"] += 1
	return state["offline_levels"] % REMIND_EVERY == 0
