extends Node3D
## Standalone fitting room. ID changes stay here until the user explicitly saves.
const VISUAL := preload("res://scenes/characters/normal_customer_visual.tscn")
const LABELS := ["헤어스타일","머리색","피부색","표정","머리 장식","얼굴 장식","유니폼"]
const OPTIONS := {
	"hair":["옆으로 넘긴 머리","양 갈래 번","웨이브","단발","뾰족 머리","포니테일"],
	"face":["반가움","활짝","싱긋","놀람"],
	"hat":["미착용","캡","비니","두건","종이모자"],
	"detail":["미착용","둥근 안경","사각 안경","반창고"]
}
const INK := Color("#192e49")
const SOFT := Color("#e8edf4")
const ORANGE := Color("#ffad50")
var ids: Dictionary
var rig: NormalCustomerMotion
var _options := {}
var _tabs: Array[Button] = []
var _message: Label
var _turn := -.24
var _drag := false
var _ui := CanvasLayer.new()

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_stage()
	add_child(_ui)
	_label("NIGHT SHIFT MART",Vector2(58,42),17)
	_label("직원 옷장",Vector2(56,67),36)
	_label("드래그하거나 화살표를 눌러 돌려보세요",Vector2(208,642),17)
	_button("‹",Vector2(72,337),Vector2(56,56),func(): _turn -= PI/4)
	_button("›",Vector2(570,337),Vector2(56,56),func(): _turn += PI/4)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel",_box(Color.WHITE,24))
	_mount(card,Vector2(682,28),Vector2(560,664))
	_label("프리셋",Vector2(716,54),21)
	for i in 4:
		_tabs.append(_button(str(i+1),Vector2(871+86*i,52),Vector2(77,44),apply_preset.bind(i)))
	for i in StaffUniform.FIELDS.size():
		var key: String = StaffUniform.FIELDS[i]
		var y := 130+i*59
		_label(LABELS[i],Vector2(716,y),18)
		if OPTIONS.has(key):
			_button("‹",Vector2(871,y),Vector2(46,40),step.bind(key,-1))
			_options[key] = _label("",Vector2(922,y),17,234)
			_button("›",Vector2(1160,y),Vector2(46,40),step.bind(key,1))
		else:
			_options[key] = []
			for j in StaffUniform.catalog[key].size():
				var swatch := _button("",Vector2(872+j*58,y),Vector2(43,40),choose.bind(key,j))
				swatch.tooltip_text = str(j+1)
				_options[key].append(swatch)
	_button("랜덤 조합",Vector2(716,562),Vector2(130,54),randomize_style)
	_button("기본값 복원",Vector2(854,562),Vector2(135,54),restore)
	_button("저장하고 적용",Vector2(997,562),Vector2(209,54),save,ORANGE)
	_message = _label("",Vector2(716,629),16,490)
	show_style(StaffUniform.read_style())

func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#dfeaf3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff6f0")
	env.ambient_light_energy = .45
	var lens := Camera3D.new()
	lens.environment = env
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 2.60
	add_child(lens)
	lens.position = Vector3(-1.05,1.6,-6)
	lens.look_at(Vector3(-1.05,.84,0))
	lens.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-46,146,0)
	light.light_energy = .46
	light.shadow_enabled = true
	add_child(light)
	var podium := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = .84
	disk.bottom_radius = .84
	disk.height = .046
	podium.mesh = disk
	podium.position.y = -.025
	add_child(podium)

func _box(color: Color, radius := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box

func _mount(node: Control, pos: Vector2, dims: Vector2) -> void:
	node.position = pos
	node.size = dims
	_ui.add_child(node)

func _label(value: String, pos: Vector2, points: int, center_width := 0) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",INK)
	if center_width>0: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mount(label,pos,Vector2(center_width,40))
	return label

func _button(value: String,pos: Vector2,dims: Vector2,fn: Callable,color := SOFT) -> Button:
	var btn := Button.new()
	btn.text = value
	btn.add_theme_font_size_override("font_size",27 if value in ["‹","›"] else 18)
	for style in ["normal","hover","pressed"]:
		btn.add_theme_color_override("font_color" if style=="normal" else "font_"+style+"_color",INK)
		btn.add_theme_stylebox_override(style,_box(color if style=="normal" else color.darkened(.09)))
	btn.pressed.connect(fn)
	_mount(btn,pos,dims)
	return btn

func show_style(style: Dictionary) -> void:
	ids = style.duplicate()
	if is_instance_valid(rig): rig.free()
	rig = VISUAL.instantiate()
	rig.position.y = .825
	add_child(rig)
	StaffUniform.dress(rig.get_node("NormalCustomer"),ids)
	rig.rotation.y = _turn
	_message.text = "저장한 외형은 다음 게임 시작부터 적용됩니다."
	for i in 4:
		_tabs[i].add_theme_stylebox_override("normal",_box(ORANGE if i==ids.base else SOFT))
	for key in _options:
		if OPTIONS.has(key):
			_options[key].text = OPTIONS[key][ids[key]]
		else:
			for i in _options[key].size():
				var box := _box(Color(StaffUniform.catalog[key][i]),14)
				box.border_color = INK
				if ids[key]==i: box.set_border_width_all(4)
				for state in ["normal","hover","pressed"]:
					_options[key][i].add_theme_stylebox_override(state,box)

func apply_preset(index: int) -> void:
	show_style(StaffUniform.preset(index))

func restore() -> void:
	apply_preset(ids.base)

func choose(key: String, index: int) -> void:
	ids[key] = index
	show_style(ids)

func step(key: String, amount: int) -> void:
	choose(key,posmod(ids[key]+amount,StaffUniform.catalog[key].size()))

func randomize_style() -> void:
	for key in StaffUniform.FIELDS:
		ids[key] = randi_range(0,StaffUniform.catalog[key].size()-1)
	show_style(ids)

func save() -> void:
	_message.text = "저장했습니다. 다음 게임 시작부터 적용됩니다." if StaffUniform.save_style(ids)==OK else "저장할 수 없습니다. 저장 폴더를 확인하세요."

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		_drag = event.pressed and event.position.x<680
	if event is InputEventMouseMotion and _drag:
		_turn += event.relative.x*.011

func _process(delta: float) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): _drag = false
	rig.rotation.y = _turn
	rig.advance_motion(0,delta)
