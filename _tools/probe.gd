extends Node
func _ready() -> void:
	for n in ["walk", "shoot", "hit", "mati"]:
		var t: Texture2D = load("res://Assets/Sprite/Musuh/Kepiting/%s.png" % n)
		print("UKURAN %s = %s" % [n, str(t.get_size())])
	var sf: SpriteFrames = (load("res://Assets/Scenes/Musuh/kepiting.tscn") as PackedScene).instantiate().get_node("AnimatedSprite2D").sprite_frames
	for a in sf.get_animation_names():
		print("ANIM %s frames=%d fps=%s loop=%s" % [a, sf.get_frame_count(a), str(sf.get_animation_speed(a)), str(sf.get_animation_loop(a))])
	print("PROBE_END")
	await get_tree().create_timer(20.0).timeout
	get_tree().quit()
