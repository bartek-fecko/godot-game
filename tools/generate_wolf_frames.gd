extends SceneTree
## Generator SpriteFrames dla wilka - jak edytor Add Frames From Sprite Sheet
## Uzywa wolf_black_full.png 384x256 6x4 => 64x64 cells

func _init() -> void:
	print("[WolfGen] start")
	var tex_path := "res://assets/characters/wolf/full_color/wolf_black_full.png"
	var out_path := "res://assets/characters/wolf/wolf_sprite_frames.tres"
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		printerr("[WolfGen] brak tekstury %s" % tex_path)
		quit(1)
		return

	var sf := SpriteFrames.new()
	const CELL := 64
	const COLS := 6

	# Mapowanie 4 kierunki x 6 klatek - 4 wiersze w arkuszu
	# Wiersz 0: down, 1: side (lewo baza, flip w prawo), 2: atak/extra, 3: up
	# Dobrane po podgladzie arkusza w edytorze - mozesz przetasowac w SpriteFrames editor
	var anims: Dictionary = {
		"idle_down": [0],
		"idle_side": [6],
		"idle_up": [18],
		"walk_down": [0, 1, 2, 3, 4, 5],
		"walk_side": [6, 7, 8, 9, 10, 11],
		"walk_up": [18, 19, 20, 21, 22, 23],
		"attack_down": [12, 13, 14, 15],
		"attack_side": [12, 13, 14, 15],
		"attack_up": [12, 13, 14, 15],
		"howl": [18, 19, 18, 19],
	}

	for anim_name in anims.keys():
		var aname: String = anim_name as String
		sf.add_animation(aname)
		var is_walk: bool = aname.begins_with("walk")
		var is_idle: bool = aname.begins_with("idle")
		var is_attack: bool = aname.begins_with("attack")
		sf.set_animation_loop(aname, is_walk or is_idle)
		if is_idle:
			sf.set_animation_speed(aname, 2.0)
		elif is_walk:
			sf.set_animation_speed(aname, 7.0)
		elif is_attack:
			sf.set_animation_speed(aname, 10.0)
		else:
			sf.set_animation_speed(aname, 3.0)

		var indices: Array = anims[aname]
		for idx in indices:
			var col: int = idx % COLS
			var row: int = idx / COLS
			var region := Rect2(col * CELL, row * CELL, CELL, CELL)
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = region
			sf.add_frame(aname, atlas, 1.0)

	if sf.has_animation("default"):
		sf.remove_animation("default")

	var err := ResourceSaver.save(sf, out_path)
	if err != OK:
		printerr("[WolfGen] blad zapisu %d" % err)
		quit(1)
		return
	print("[WolfGen] zapisano %s" % out_path)
	for a in sf.get_animation_names():
		print("  %s: %d f, %.1f fps loop=%s" % [a, sf.get_frame_count(a), sf.get_animation_speed(a), sf.get_animation_loop(a)])
	quit(0)
