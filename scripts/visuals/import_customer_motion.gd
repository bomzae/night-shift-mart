@tool
extends EditorScenePostImport
## Godot pads the glTF clips with rest tracks for pivots animated by another
## clip. Keep the eye layer independent when it plays over the walking cycle.

func _post_import(scene: Node) -> Object:
	var player := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var clips: Array[StringName] = [&"Idle", &"Walk", &"Blink"]
	if player.has_animation(&"ShelfBump"):
		clips.append(&"ShelfBump")
	for clip_name in clips:
		var clip := player.get_animation(clip_name)
		var is_blink := clip_name == &"Blink"
		clip.loop_mode = Animation.LOOP_NONE if is_blink or clip_name == &"ShelfBump" else Animation.LOOP_LINEAR
		for track in range(clip.get_track_count() - 1, -1, -1):
			var path := clip.track_get_path(track)
			var pivot := path.get_name(path.get_name_count() - 1)
			var is_eye_track := pivot == &"BlinkOpen" or pivot == &"BlinkLine"
			if is_eye_track != is_blink:
				clip.remove_track(track)
	return scene
