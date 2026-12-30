extends Node2D
class_name Frogs

@export var frog_scene : PackedScene
@export var num_debug_players := 2
@export var desires : Desires
@export var map : Map
@export var progression : Progression

@export var num_desires_bounds := OneButton.config.num_desires_bounds_per_player

var frogs : Array[Frog] = []

var positions_per_frog_count : Array = [
	[],
	[Vector2(0, 0.5)],
	[Vector2(0, 0.25), Vector2(1, 0.75)],
	[Vector2(0, 0.25), Vector2(1, 0.5), Vector2(0, 0.75)],
	[Vector2(0, 0.2), Vector2(1, 0.4), Vector2(0, 0.6), Vector2(1, 0.8)]
]

func _ready() -> void:
	desires.generate_all_possible()
	spawn_debug_players()

func count() -> int:
	return frogs.size()

## Returns 1.0 if at max players, 0.0 if at min players, and then everything in-between accordingly
func count_ratio() -> float:
	return (count() - OneButton.config_system.input_min_players_bound) / float(OneButton.config_system.input_max_players_bound - OneButton.config_system.input_min_players_bound)

func spawn_debug_players() -> void:
	if not OS.is_debug_build(): return
	if num_debug_players <= 0: return
	spawn_multiple(num_debug_players)

func spawn_multiple(num:int) -> void:
	for i in range(num):
		spawn()

func _on_player_spawn_requested(_btn:ObgInputButton) -> ObgPlayerSystem:
	return spawn()

func spawn() -> Frog:
	var f : Frog = frog_scene.instantiate()
	var num_desires := randi_range(num_desires_bounds.x, num_desires_bounds.y)
	if OneButton.config.all_players_have_same_desires: num_desires = 3
	f.module_desires.set_all(desires.get_next_desires(num_desires))
	f.place_on_leaf(map.get_next_leaf())
	f.killed.connect(_on_frog_killed)
	f.scored.connect(_on_frog_scored)
	f.lives_changed.connect(_on_frog_lives_changed)
	f.request_leaf_reposition.connect(_on_leaf_reposition_requested)
	frogs.append(f)
	add_child(f)
	return f

func _on_frog_scored(s:float) -> void:
	progression.change_score(s)

func _on_frog_lives_changed(dl:int) -> void:
	progression.change_lives(dl)

func _on_leaf_reposition_requested(f:Frog, dy:int) -> void:
	var new_leaf := map.get_leaf_in_direction(f.leaf, dy)
	if not map.is_leaf_available(new_leaf): return
	map.give_back_leaf(f.leaf)
	map.take_leaf(new_leaf)
	f.place_on_leaf(new_leaf)

func _on_frog_killed(f:Frog) -> void:
	frogs.erase(f)
	desires.give_back_desires(f.module_desires.get_all())
	map.give_back_leaf(f.leaf)

func refresh_positions() -> void:
	var num := frogs.size()
	var positions = positions_per_frog_count[num]
	for i in range(positions.size()):
		var pos_rel : Vector2 = positions[i]
		frogs[i].set_position(pos_rel * OneButton.config.map_size)
		frogs[i].set_facing_direction(Vector2.RIGHT if is_zero_approx(pos_rel.x) else Vector2.LEFT)
