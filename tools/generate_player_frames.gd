extends SceneTree
## Generator SpriteFrames dla gracza - uzywa narzedzi Godota (AtlasTexture) jak edytor
## Uruchom: Godot --headless -s res://tools/generate_player_frames.gd

func _init() -> void:
	print("[Generator] start")
	var tex_path := "res://assets/characters/player/skull knight.png"
	var out_path := "res://assets/characters/player/sprite_frames.tres"
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		printerr("[Generator] nie znaleziono tekstury: %s" % tex_path)
		quit(1)
		return

	var sf := SpriteFrames.new()

	# Mapowanie z .aseprite (55 frames, canvas 65x64) - row-major 6x9
	# Te same kwadraty ktore zaznaczasz w edytorze "Add Frames From Sprite Sheet"
	const CELL_W := 65
	const CELL_H := 64
	const COLS := 6

	var anims: Dictionary = {
		"idle_down": [27, 28, 29, 30, 31, 32],
		"idle_side": [33, 34, 35, 36, 37, 38],
		"idle_up": [39, 40, 41, 42, 43],
		"run_down": [8, 9, 10, 11, 12, 13],
		"run_side": [15, 16, 17, 18, 19, 20],
		"run_up": [21, 22, 23, 24, 25, 26],
		"slash_down": [44, 45, 46, 47, 48],
		"slash_side": [44, 45, 46, 47, 48],
		"slash_up": [49, 50, 51, 52],
	}

	for anim_name in anims.keys():
		var aname: String = anim_name as String
		sf.add_animation(aname)
		var is_idle: bool = aname.begins_with("idle")
		var is_run: bool = aname.begins_with("run")
		sf.set_animation_loop(aname, is_idle or is_run)
		if is_idle:
			sf.set_animation_speed(aname, 3.0)
		elif is_run:
			sf.set_animation_speed(aname, 8.0)
		else:
			sf.set_animation_speed(aname, 14.0)

		var indices: Array = anims[aname]
		for idx in indices:
			var col: int = idx % COLS
			var row: int = idx / COLS
			var region := Rect2(col * CELL_W, row * CELL_H, CELL_W, CELL_H)
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = region
			sf.add_frame(aname, atlas, 1.0)

	# Usun domyslna animacje "default" jesli istnieje
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var err := ResourceSaver.save(sf, out_path)
	if err != OK:
		printerr("[Generator] blad zapisu %s: %d" % [out_path, err])
		quit(1)
		return

	print("[Generator] zapisano: %s" % out_path)
	for a in sf.get_animation_names():
		print("  %s: %d frames, %.1f fps, loop=%s" % [a, sf.get_frame_count(a), sf.get_animation_speed(a), sf.get_animation_loop(a)])
	quit(0)
