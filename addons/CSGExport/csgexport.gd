#This script is created by: mohammedzero43 (Xtremezero), please give credits if remixed or shared
#feel free to report bugs and suggest improvements at mohammedzero43@gmail.com
@tool
extends EditorPlugin

var button_csg := Button.new()
var object_name := ""
var obj: Node3D = null

var objcont := ""
var matcont := ""
var fdialog: FileDialog

func _enter_tree():
	var selection = get_editor_interface().get_selection()
	selection.selection_changed.connect(_selectionchanged)

	button_csg.text = "Export CSGMesh to .obj"
	button_csg.pressed.connect(_on_csg_pressed)

	add_control_to_container(CONTAINER_SPATIAL_EDITOR_MENU, button_csg)
	button_csg.visible = false

func _exit_tree():
	remove_control_from_container(CONTAINER_SPATIAL_EDITOR_MENU, button_csg)
	button_csg.queue_free()

func _selectionchanged():
	var selected = get_editor_interface().get_selection().get_selected_nodes()
	if selected.size() == 1 and selected[0] is CSGCombiner3D:
		object_name = selected[0].name
		obj = selected[0]
		button_csg.visible = true
	else:
		button_csg.visible = false

func _on_csg_pressed():
	exportcsg()

func exportcsg():
	objcont = ""
	matcont = ""

	var mesh_data = obj.get_meshes()
	if mesh_data.is_empty():
		return

	var mesh: ArrayMesh = mesh_data[-1]
	var vertcount := 0

	objcont += "mtllib %s.mtl\n" % object_name
	objcont += "o %s\n" % object_name

	var blank_material := StandardMaterial3D.new()
	blank_material.resource_name = "BlankMaterial"

	for t in range(mesh.get_surface_count()):
		var arrays = mesh.surface_get_arrays(t)

		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]

		var mat: StandardMaterial3D = mesh.surface_get_material(t)
		if mat == null:
			mat = blank_material

		# Vertices
		for v in verts:
			objcont += "v %f %f %f\n" % [v.x, v.y, v.z]

		# UVs
		for uv in uvs:
			objcont += "vt %f %f\n" % [uv.x, uv.y]

		# Normals
		for n in normals:
			objcont += "vn %f %f %f\n" % [n.x, n.y, n.z]

		objcont += "g surface%d\n" % t
		objcont += "usemtl %s\n" % mat.resource_name

		# Faces (triangles)
		for i in range(0, verts.size(), 3):
			var a = i + 1 + vertcount
			var b = i + 2 + vertcount
			var c = i + 3 + vertcount

			objcont += "f %d/%d/%d %d/%d/%d %d/%d/%d\n" % [
				c, c, c,
				b, b, b,
				a, a, a
			]

		vertcount += verts.size()

		# Material export
		matcont += "newmtl %s\n" % mat.resource_name
		matcont += "Kd %f %f %f\n" % [
			mat.albedo_color.r,
			mat.albedo_color.g,
			mat.albedo_color.b
		]
		matcont += "Ke %f %f %f\n" % [
			mat.emission.r,
			mat.emission.g,
			mat.emission.b
		]
		matcont += "d %f\n" % mat.albedo_color.a

	# FileDialog (Godot 4)
	fdialog = FileDialog.new()
	fdialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	fdialog.access = FileDialog.ACCESS_RESOURCES
	fdialog.title = "Export CSGMesh"
	fdialog.size = Vector2i(700, 450)

	get_editor_interface().get_base_control().add_child(fdialog)
	fdialog.dir_selected.connect(on_file_dialog_ok)
	fdialog.popup_centered()

func on_file_dialog_ok(path: String):
	var obj_path = "%s/%s.obj" % [path, object_name]
	var mtl_path = "%s/%s.mtl" % [path, object_name]

	var objfile = FileAccess.open(obj_path, FileAccess.WRITE)
	objfile.store_string(objcont)

	var mtlfile = FileAccess.open(mtl_path, FileAccess.WRITE)
	mtlfile.store_string(matcont)

	print("CSG Mesh Exported")

	get_editor_interface().get_resource_filesystem().scan()
