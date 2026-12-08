extends Node2D

const BATTLE_TRANSITION_SCENE = preload(Scene.BATTLE_TRANSITION)
const BATTLE_SCENE = preload(Scene.BATTLE)
const SKILL_TREE_SCENE = preload(Scene.SKILL_TREE)
const CHUNK_FOLDER = "res://world/chunks"
const CHUNK_SIZE = Vector2(384, 224)

var chunk_paths = {}
var loaded_chunks = {}
var current_chunk = Vector2i(999999, 999999)

func _ready():
	AudioManager.play_bgm(Audio.MAP)
	
	$HUD/HeartBar.setup(BattleManager.player_data.max_hp, BattleManager.player_data.current_hp)
	$HUD/CoinCounter.update_coins(GameManager.coins)
	$HUD/XPBar.update_xp_bar(GameManager.current_xp, GameManager.next_level_xp, GameManager.level)
	
	load_chunk_paths()
	update_chunks(get_player_chunk())

func _process(_delta):
	var player_chunk = get_player_chunk()
	
	if player_chunk != current_chunk:
		update_chunks(player_chunk)

func load_chunk_paths():
	var directory = DirAccess.open(CHUNK_FOLDER)
	
	for file in directory.get_files():
		if not file.ends_with(".tscn"):
			continue
		
		var coordinates = file.trim_suffix(".tscn").trim_prefix("chunk_").split("_")
		
		var x = int(coordinates[0])
		var y = int(coordinates[1])
		
		chunk_paths[Vector2i(x, y)] = CHUNK_FOLDER + "/" + file

func get_player_chunk() -> Vector2i:
	var player_position = to_local($Player.global_position)
	
	return Vector2i(
		floori(player_position.x / CHUNK_SIZE.x),
		floori(player_position.y / CHUNK_SIZE.y)
	)

func update_chunks(center: Vector2i):
	current_chunk = center
	
	var chunks_to_keep = {}
	
	for y in range(center.y - 1, center.y + 2):
		for x in range(center.x - 1, center.x + 2):
			var coordinates = Vector2i(x, y)
			
			chunks_to_keep[coordinates] = true
			
			if loaded_chunks.has(coordinates):
				continue
			
			if not chunk_paths.has(coordinates):
				continue
			
			var chunk_scene = load(chunk_paths[coordinates])
			var chunk = chunk_scene.instantiate()
			
			$Chunks.add_child(chunk)
			chunk.position = Vector2(coordinates) * CHUNK_SIZE
			
			connect_enemy_signals()
			
			loaded_chunks[coordinates] = chunk
	
	for coordinates in loaded_chunks.keys():
		if chunks_to_keep.has(coordinates):
			continue
		
		loaded_chunks[coordinates].queue_free()
		loaded_chunks.erase(coordinates)

func connect_enemy_signals():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.battle_requested.is_connected(_on_battle_requested):
			enemy.battle_requested.connect(_on_battle_requested)

func _on_battle_requested(enemy):
	AudioManager.stop_bgm()
	
	get_tree().paused = true
	
	BattleManager.enemy_data = enemy.data.duplicate()
	BattleManager.current_enemy = enemy
	
	var battle_transition = BATTLE_TRANSITION_SCENE.instantiate()
	add_child(battle_transition)
	
	await battle_transition.play_enter_start(enemy.data.transition_sprite)
	
	var battle = BATTLE_SCENE.instantiate()
	add_child(battle)
	
	battle.battle_finished.connect(_on_battle_finished)
	
	await battle_transition.play_enter_end()

func _on_battle_finished():
	AudioManager.play_bgm(Audio.MAP)
	
	$HUD/HeartBar.update_hearts(BattleManager.player_data.current_hp)
	$HUD/CoinCounter.update_coins(GameManager.coins)
	$HUD/XPBar.update_xp_bar(GameManager.current_xp, GameManager.next_level_xp, GameManager.level)
	
	get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skill_tree"):
		AudioManager.play_sound(Audio.CONFIRM)
		
		get_tree().paused = true
		
		var skill_tree = SKILL_TREE_SCENE.instantiate()
		
		skill_tree.closed.connect(_on_skill_tree_closed)
		
		add_child(skill_tree)

func _on_skill_tree_closed() -> void:
	$HUD/HeartBar.setup(BattleManager.player_data.max_hp, BattleManager.player_data.current_hp)
	
	get_tree().paused = false
