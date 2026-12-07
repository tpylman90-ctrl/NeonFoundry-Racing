extends Resource
## Build-time snapshot of the real Metro plot + road phases, split by root
## batch so main-thread scene instantiation can yield between batches.
const SCHEMA := 4
const DIRECTORY := "res://prebaked_feed"
const FIRST_ROW := 7
const LAST_ROW := 17
const FIRST_COL := 2
const LAST_COL := 6
@export var revision := SCHEMA
@export var cell := Vector2i.ZERO
@export var pages: Array[Dictionary] = []
@export var plan: Dictionary = {}
@export var merged_block: Dictionary = {}
@export var tile_metadata: Dictionary = {}

static func path_for(k: Vector2i) -> String:
	return "%s/cell_%d_%d.res" % [DIRECTORY,k.x,k.y]

static func includes(k: Vector2i) -> bool:
	return k.x >= FIRST_COL and k.x <= LAST_COL and k.y >= FIRST_ROW and k.y <= LAST_ROW

func valid_for(k: Vector2i) -> bool:
	return revision == SCHEMA and cell == k and plan.has_all(["plants","lanes","fixtures"])
