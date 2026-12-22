extends Node
## Photographs every map for the colony map screen, with the same renderer the game uses:
## assets/maps/<id>.webp. Run it again after changing a scenario's map or the ground.
##
## Run: tools\map_pictures.cmd   (needs a window, the pictures come from the rendered screen)

const OUT: String = "res://assets/maps"
const SIZE: Vector2i = Vector2i(640, 400)
const QUALITY: float = 0.86

var argument: String = ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await get_tree().create_timer(1.0).timeout
	var ids: PackedStringArray = Scenarios.ids()
	ids.append(Scenarios.SANDBOX_ID)
	ids.append(Scenarios.MENU_ID)
	for id: String in ids:
		await _picture(Scenarios.by_id(id))
	print("MAP PICTURES OK: %d in %s" % [ids.size(), OUT])
	get_tree().quit()


func _picture(def: ScenarioDef) -> void:
	var studio: SubViewport = SubViewport.new()
	studio.size = SIZE + Vector2i.ONE * int(WorldView.FRAME * 2.0)
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(studio)
	var view: WorldView = WorldView.new()
	view.auto_refresh = false
	view.size = Vector2(studio.size)
	studio.add_child(view)
	# The colony at work, about a third into a good run.
	var sim: ColonySim = ColonySim.new(def, def.solved_rules())
	var seconds: int = maxi(int(float(def.par_time) * 0.35), 20)
	for step: int in seconds * ColonySim.TICKS_PER_SECOND:
		sim.step()
	# Frost and flood hide the ground.
	while sim.freezing or sim.map.flooded:
		sim.step()
	view.set_sim(sim)
	for frame: int in 6:
		view.write_ants()
		view.refresh(0.2)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = studio.get_texture().get_image()
	var area: Rect2i = Rect2i(view.window_rect())
	image.get_region(area).save_webp("%s/%s.webp" % [OUT, def.id], true, QUALITY)
	studio.queue_free()
