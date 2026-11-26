extends Node
# SKRIP SEMENTARA: uji sistem serang. Aman dihapus.

func _ready() -> void:
	var root: Node = (load("res://Assets/Scenes/Level/area_1_1.tscn") as PackedScene).instantiate()
	add_child(root)
	for i in 5:
		await get_tree().physics_frame

	var kepiting = root.get_node("KepitingArea/KepitingRoamingBukit")
	kepiting.speed = 0.0
	kepiting.can_shoot = false
	kepiting.shoot_timer.stop()
	kepiting.tower_butuh_deteksi_player = true
	var pemain = root.get_node("Player")
	print("TEST skala kepiting=%s hp=%d posisi=%s" % [str(kepiting.scale), kepiting.hp, str(kepiting.global_position)])

	# Tempatkan player 300 px di kiri kepiting, menghadap kanan
	pemain.pindah_ke(Vector2(kepiting.global_position.x - 300.0 - 216.0, 256.0 - 420.0))
	for i in 30:
		await get_tree().physics_frame
	pemain.player.flip_h = false
	print("TEST player on_floor=%s pos=%s" % [str(pemain.is_on_floor()), str(pemain.global_position)])

	for serangan in 4:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		pemain._unhandled_input(ev)
		print("DIAG mulai: is_attacking=%s anim=%s frames_tombak=%d loop=%s" % [str(pemain.is_attacking), pemain.player.animation, pemain.player.sprite_frames.get_frame_count("tombak"), str(pemain.player.sprite_frames.get_animation_loop("tombak"))])
		var angin_pernah := false
		for i in 120:
			await get_tree().physics_frame
			if i % 6 == 0 and serangan == 0:
				print("DIAG i=%d anim=%s frame=%d attacking=%s" % [i, pemain.player.animation, pemain.player.frame, str(pemain.is_attacking)])
			if pemain._angin.emitting:
				angin_pernah = true
			if not pemain.is_attacking and i > 5:
				break
		var ada: bool = is_instance_valid(kepiting) and not kepiting.mati
		print("TEST serangan %d: angin=%s hp_kepiting=%s hidup=%s" % [serangan + 1, str(angin_pernah), str(kepiting.hp) if is_instance_valid(kepiting) else "-", str(ada)])
		for i in 15:
			await get_tree().physics_frame
	for i in 40:
		await get_tree().physics_frame
	print("TEST kepiting masih ada di scene: ", is_instance_valid(kepiting))
	print("TEST_END")
	await get_tree().create_timer(30.0).timeout
	get_tree().quit()
