@tool
extends RefCounted
## Pictures for the capture_view tool: the editor viewport, or a scene, 3D model,
## mesh or texture rendered off-screen. Images are saved under CAPTURE_DIR and
## shown in the chat; providers that accept images also send them to the model.
##
## Rendering a scene here never runs its game code: only @tool scripts run in
## the editor, exactly as when the scene is open in a tab.

const CAPTURE_DIR := "res://.godot/ia_dash/captures"
const MODEL_EXT := ["glb", "gltf", "fbx", "obj", "blend", "dae", "mesh"]
const ANGLES := {
	"three_quarter": Vector3(1.0, 0.65, 1.15),
	"front": Vector3(0.0, 0.2, 1.0),
	"back": Vector3(0.0, 0.2, -1.0),
	"side": Vector3(1.0, 0.2, 0.0),
	"top": Vector3(0.0, 1.0, 0.02),
}


## args: {target?: "editor" | "current" | res:// path, view?: "auto"|"2d"|"3d",
##        width?, height?, angle?, camera?: "scene"|"auto"}
## Returns {ok, content, image?}. A coroutine: always await it.
static func capture(args: Dictionary) -> Dictionary:
	var target := str(args.get("target", "editor")).strip_edges()
	if target.is_empty():
		target = "editor"
	var w := clampi(int(args.get("width", 960)), 64, 1920)
	var h := clampi(int(args.get("height", 540)), 64, 1920)
	var img: Image
	var what := ""
	if target == "editor":
		var r := await _editor_view(str(args.get("view", "auto")), w, h)
		if r.has("error"):
			return {"ok": false, "content": r.error}
		img = r.image
		what = r.what
	else:
		var r2 := await _render_target(target, args, w, h)
		if r2.has("error"):
			return {"ok": false, "content": r2.error}
		img = r2.image
		what = r2.what
	if img == null or img.is_empty():
		return {"ok": false, "content": "The capture came out empty."}
	img.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR))
	var path := CAPTURE_DIR.path_join("cap_%d_%d.png" % [Time.get_unix_time_from_system(), Time.get_ticks_msec() % 100000])
	if img.save_png(path) != OK:
		return {"ok": false, "content": "Could not save the capture."}
	return {
		"ok": true,
		"content": "Captured %s (%d×%d), saved as %s. The user sees it in the chat." % [what, img.get_width(), img.get_height(), path],
		"image": path,
	}


# --- Image files ----------------------------------------------------------------

const IMAGE_EXT := ["png", "jpg", "jpeg", "webp", "svg", "bmp", "tga"]
const SHOW_MAX := 1568


## args: {path: res://, user:// or absolute path of an image file, caption?}
## Copies the picture into CAPTURE_DIR (so the chat keeps it) and returns
## {ok, content, image?} like capture().
static func show_image(args: Dictionary) -> Dictionary:
	var src := str(args.get("path", "")).strip_edges().trim_prefix("<").trim_suffix(">")
	if src.begins_with("file://"):
		src = src.trim_prefix("file://")
		if src.length() > 2 and src[0] == "/" and src[2] == ":":
			src = src.substr(1)  # file:///C:/x -> C:/x
	if src.begins_with("~"):
		var home := OS.get_environment("USERPROFILE") if OS.has_environment("USERPROFILE") else OS.get_environment("HOME")
		src = home + src.substr(1)
	if src.is_empty():
		return {"ok": false, "content": "Give the path of an image file."}
	var ext := src.get_extension().to_lower()
	if not IMAGE_EXT.has(ext):
		return {"ok": false, "content": "Not an image file (supported: %s)." % ", ".join(IMAGE_EXT)}
	var abs := ProjectSettings.globalize_path(src) if src.begins_with("res://") or src.begins_with("user://") else src
	if not FileAccess.file_exists(abs):
		return {"ok": false, "content": "No image at %s." % src}
	var img := Image.new()
	var err := img.load_svg_from_string(FileAccess.get_file_as_string(abs)) if ext == "svg" else img.load(abs)
	if err != OK or img.is_empty():
		return {"ok": false, "content": "Could not read the image %s." % src}
	_fit(img, SHOW_MAX, SHOW_MAX)
	if img.detect_alpha() == Image.ALPHA_NONE:
		img.convert(Image.FORMAT_RGB8)
	else:
		img.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR))
	var path := CAPTURE_DIR.path_join("img_%d_%d.png" % [Time.get_unix_time_from_system(), Time.get_ticks_msec() % 100000])
	if img.save_png(path) != OK:
		return {"ok": false, "content": "Could not copy the image into the chat."}
	return {
		"ok": true,
		"content": "Showing %s (%d×%d) to the user in the chat." % [src.get_file(), img.get_width(), img.get_height()],
		"image": path,
	}


# --- Editor viewport -----------------------------------------------------------

static func _editor_view(view: String, w: int, h: int) -> Dictionary:
	var root := EditorInterface.get_edited_scene_root()
	if view == "auto":
		view = "3d" if root != null and _is_3d(root) else "2d"
	var vp: SubViewport = EditorInterface.get_editor_viewport_3d(0) if view == "3d" else EditorInterface.get_editor_viewport_2d()
	if vp == null:
		return {"error": "No %s editor viewport." % view.to_upper()}
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img == null or img.is_empty() or img.get_width() < 8:
		# The viewport of a hidden editor tab does not draw: render the scene instead.
		if root:
			return await _render_target("current", {}, w, h)
		return {"error": "The %s view is not visible and no scene is open." % view.to_upper()}
	_fit(img, w, h)
	return {"image": img, "what": "the %s editor view%s" % [view.to_upper(), (" of " + root.scene_file_path) if root and not root.scene_file_path.is_empty() else ""]}


# --- Off-screen render -------------------------------------------------------------

static func _render_target(target: String, args: Dictionary, w: int, h: int) -> Dictionary:
	var node: Node
	var what := target
	var force_auto := str(args.get("camera", "scene")) == "auto"
	if target == "current":
		var root := EditorInterface.get_edited_scene_root()
		if root == null:
			return {"error": "No scene is open in the editor."}
		node = root.duplicate()
		what = root.scene_file_path if not root.scene_file_path.is_empty() else "the open scene"
	else:
		if not target.begins_with("res://"):
			target = "res://" + target.trim_prefix("/")
		if not ResourceLoader.exists(target):
			return {"error": "%s not found." % target}
		var ext := target.get_extension().to_lower()
		var res := load(target)
		if res is Texture2D:
			var timg := (res as Texture2D).get_image()
			if timg == null or timg.is_empty():
				return {"error": "Could not read the texture %s." % target}
			timg = timg.duplicate()
			if timg.is_compressed():
				timg.decompress()
			_fit(timg, w, h)
			return {"image": timg, "what": target}
		if res is PackedScene:
			node = (res as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_DISABLED)
			if MODEL_EXT.has(ext):
				force_auto = true
		elif res is Mesh:
			var mi := MeshInstance3D.new()
			mi.mesh = res
			node = mi
			force_auto = true
		else:
			return {"error": "Cannot picture %s (%s). Use a scene, a 3D model, a mesh or a texture." % [target, res.get_class() if res else "unknown"]}
	if node == null:
		return {"error": "Could not instantiate %s." % target}

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_4X
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var kind := "3d" if _is_3d(node) else ("ui" if node is Control else "2d")
	if kind == "ui":
		# UI is laid out for the game window; picture it at that size, then scale.
		vp.size = _game_size()
	else:
		vp.size = Vector2i(w, h)
	EditorInterface.get_base_control().add_child(vp)
	vp.add_child(node)
	if kind == "3d":
		_setup_3d(vp, node, force_auto, str(args.get("angle", "three_quarter")))
	elif kind == "2d":
		_setup_2d(vp, node, force_auto)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return {"error": "The render came out empty."}
	_fit(img, w, h)
	return {"image": img, "what": "%s (%s render)" % [what, kind.to_upper()]}


static func _setup_3d(vp: SubViewport, root: Node, force_auto: bool, angle: String) -> void:
	var cams := root.find_children("*", "Camera3D", true, false)
	if root is Camera3D:
		cams.push_front(root)
	var have_env := not root.find_children("*", "WorldEnvironment", true, false).is_empty()
	var have_light := not root.find_children("*", "DirectionalLight3D", true, false).is_empty() or not root.find_children("*", "OmniLight3D", true, false).is_empty() or not root.find_children("*", "SpotLight3D", true, false).is_empty()
	if not have_env:
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.16, 0.17, 0.2)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.75, 0.78, 0.85)
		env.ambient_light_energy = 0.55
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		var we := WorldEnvironment.new()
		we.environment = env
		vp.add_child(we)
	if not have_light:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, -35, 0)
		sun.light_energy = 1.1
		vp.add_child(sun)
		var fill := DirectionalLight3D.new()
		fill.rotation_degrees = Vector3(-20, 145, 0)
		fill.light_energy = 0.35
		vp.add_child(fill)
	if not cams.is_empty() and not force_auto:
		(cams[0] as Camera3D).make_current()
		return
	var box := _aabb_3d(root)
	var cam := Camera3D.new()
	cam.fov = 40.0
	vp.add_child(cam)
	var dir: Vector3 = ANGLES.get(angle, ANGLES.three_quarter)
	dir = dir.normalized()
	var center := box.get_center()
	var radius := maxf(box.size.length() * 0.5, 0.25)
	var aspect := float(vp.size.x) / float(vp.size.y)
	var half := deg_to_rad(cam.fov * 0.5)
	if aspect < 1.0:
		half = atan(tan(half) * aspect)
	var dist := radius / sin(half) * 1.05
	cam.near = maxf(0.01, dist - radius * 3.0)
	cam.far = dist + radius * 4.0
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	cam.look_at_from_position(center + dir * dist, center, up)
	cam.make_current()


static func _aabb_3d(root: Node) -> AABB:
	var box := AABB()
	var first := true
	var list: Array[Node] = [root]
	list.append_array(root.find_children("*", "VisualInstance3D", true, false))
	for n in list:
		if not n is VisualInstance3D:
			continue
		var vi := n as VisualInstance3D
		var b := vi.global_transform * vi.get_aabb()
		if b.size == Vector3.ZERO:
			continue
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	return box


static func _setup_2d(vp: SubViewport, root: Node, force_auto: bool) -> void:
	var cams := root.find_children("*", "Camera2D", true, false)
	if root is Camera2D:
		cams.push_front(root)
	if not cams.is_empty() and not force_auto:
		(cams[0] as Camera2D).make_current()
		return
	var rect := _rect_2d(root)
	var cam := Camera2D.new()
	vp.add_child(cam)
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		cam.position = Vector2(vp.size) * 0.5
	else:
		rect = rect.grow(maxf(rect.size.x, rect.size.y) * 0.06)
		cam.position = rect.get_center()
		var z := minf(vp.size.x / rect.size.x, vp.size.y / rect.size.y)
		cam.zoom = Vector2(z, z)
	cam.make_current()
	# The background is the project's default clear color, as in the game.


## Bounds of what a 2D scene draws: sprites, tile layers, controls, shapes.
static func _rect_2d(root: Node) -> Rect2:
	var out := Rect2()
	var first := true
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "CanvasItem", true, false))
	for n in nodes:
		if _in_canvas_layer(n, root):
			continue  # HUDs stay on screen whatever the camera does
		var r := Rect2()
		var xf := Transform2D.IDENTITY
		if n is Node2D:
			xf = (n as Node2D).global_transform
		elif n is Control:
			xf = (n as Control).get_global_transform()
		if n is TileMapLayer:
			var tl := n as TileMapLayer
			var used := tl.get_used_rect()
			if used.size == Vector2i.ZERO or tl.tile_set == null:
				continue
			var ts := Vector2(tl.tile_set.tile_size)
			r = Rect2(Vector2(used.position) * ts, Vector2(used.size) * ts)
		elif n is Sprite2D or n is Control:
			r = n.call("get_rect")
			if n is Control:
				r.position = Vector2.ZERO  # get_global_transform already places it
		elif n is CollisionShape2D and (n as CollisionShape2D).shape:
			r = (n as CollisionShape2D).shape.get_rect()
		elif n is Polygon2D and not (n as Polygon2D).polygon.is_empty():
			var pts := (n as Polygon2D).polygon
			r = Rect2(pts[0], Vector2.ZERO)
			for p in pts:
				r = r.expand(p)
		else:
			continue
		var g := xf * r
		out = g if first else out.merge(g)
		first = false
	return out


static func _in_canvas_layer(n: Node, root: Node) -> bool:
	var p := n
	while p != null and p != root.get_parent():
		if p is CanvasLayer:
			return true
		p = p.get_parent()
	return false


static func _is_3d(n: Node) -> bool:
	if n is Node3D:
		return true
	if n is CanvasItem:
		return false
	return not n.find_children("*", "VisualInstance3D", true, false).is_empty()


static func _game_size() -> Vector2i:
	var gw := int(ProjectSettings.get_setting("display/window/size/viewport_width", 1152))
	var gh := int(ProjectSettings.get_setting("display/window/size/viewport_height", 648))
	return Vector2i(maxi(gw, 64), maxi(gh, 64))


## Scales down (never up) to fit inside w×h, keeping the aspect ratio.
static func _fit(img: Image, w: int, h: int) -> void:
	if img.is_compressed():
		img.decompress()
	var k := minf(float(w) / img.get_width(), float(h) / img.get_height())
	if k < 1.0:
		img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
