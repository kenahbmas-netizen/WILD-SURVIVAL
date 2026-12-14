extends Control

const ANIMALS := [
	{"name": "RUSA", "diet": "Herbivora", "habitat": "Hutan dan padang rumput", "speed": 1.0},
	{"name": "KELINCI", "diet": "Herbivora", "habitat": "Padang rumput", "speed": 1.2},
	{"name": "BERANG-BERANG", "diet": "Omnivora", "habitat": "Sungai dan danau", "speed": 0.9},
	{"name": "SERIGALA", "diet": "Karnivora", "habitat": "Hutan dan pegunungan", "speed": 1.1}
]

var selected_animal: Dictionary = {}
var hunger := 100.0
var thirst := 100.0
var energy := 100.0
var age_stage := 0
var elapsed := 0.0
var player_position := Vector2(640, 390)
var status_label: Label
var info_label: Label
var game_layer: Control
var menu_layer: Control
var stats_label: Label

const AGE_STAGES := ["Balita", "Anak-anak", "Remaja", "Dewasa", "Tua", "Super tua", "Super super tua", "Tamat"]

func _ready() -> void:
	_build_background()
	_show_animal_selection()

func _process(delta: float) -> void:
	if selected_animal.is_empty():
		return
	elapsed += delta
	hunger = maxf(0.0, hunger - delta * 0.22)
	thirst = maxf(0.0, thirst - delta * 0.30)
	energy = maxf(0.0, energy - delta * 0.12)
	if elapsed >= 90.0:
		elapsed = 0.0
		age_stage = mini(age_stage + 1, AGE_STAGES.size() - 1)
	_update_stats()
	if hunger <= 0.0 or thirst <= 0.0:
		_show_status("Kondisi kritis! Cari makanan atau air.")

func _build_background() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#183b2b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var horizon := ColorRect.new()
	horizon.color = Color("#315b37")
	horizon.position = Vector2(0, 420)
	horizon.size = Vector2(1280, 300)
	add_child(horizon)
	for i in range(18):
		var tree := Polygon2D.new()
		var x := float((i * 97 + 31) % 1280)
		var y := float(280 + (i * 43) % 150)
		tree.polygon = PackedVector2Array([Vector2(x, y - 75), Vector2(x - 34, y + 8), Vector2(x + 34, y + 8)])
		tree.color = Color("#244b31") if i % 2 == 0 else Color("#38613a")
		add_child(tree)

func _show_animal_selection() -> void:
	menu_layer = _make_panel(Vector2(330, 110), Vector2(620, 500))
	var title := _make_label("WILD SURVIVAL", 34)
	title.position = Vector2(95, 25)
	menu_layer.add_child(title)
	var subtitle := _make_label("Pilih hewan pertamamu", 19)
	subtitle.position = Vector2(95, 78)
	menu_layer.add_child(subtitle)
	for i in range(ANIMALS.size()):
		var animal: Dictionary = ANIMALS[i]
		var button := Button.new()
		button.text = "%s  •  %s" % [animal.name, animal.diet]
		button.position = Vector2(90, 135 + i * 68)
		button.size = Vector2(440, 52)
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(_select_animal.bind(i))
		menu_layer.add_child(button)
	var note := _make_label("Prototype awal • fitur akan dikembangkan bertahap", 14)
	note.position = Vector2(95, 430)
	menu_layer.add_child(note)

func _select_animal(index: int) -> void:
	selected_animal = ANIMALS[index]
	menu_layer.queue_free()
	_build_game_ui()
	_show_status("Kamu memulai sebagai %s. Jelajahi habitat!" % selected_animal.name)

func _build_game_ui() -> void:
	game_layer = Control.new()
	game_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(game_layer)
	var header := _make_panel(Vector2(20, 18), Vector2(430, 145))
	game_layer.add_child(header)
	var name_label := _make_label("%s  |  %s" % [selected_animal.name, selected_animal.diet], 22)
	name_label.position = Vector2(18, 12)
	header.add_child(name_label)
	stats_label = _make_label("", 17)
	stats_label.position = Vector2(18, 52)
	header.add_child(stats_label)
	info_label = _make_label("Habitat: %s" % selected_animal.habitat, 16)
	info_label.position = Vector2(18, 105)
	header.add_child(info_label)
	var animal_marker := Polygon2D.new()
	animal_marker.name = "PlayerMarker"
	animal_marker.polygon = PackedVector2Array([Vector2(0, -24), Vector2(20, 0), Vector2(0, 24), Vector2(-20, 0)])
	animal_marker.color = Color("#e5d6a4")
	animal_marker.position = player_position
	game_layer.add_child(animal_marker)
	var controls := _make_panel(Vector2(1010, 480), Vector2(245, 215))
	game_layer.add_child(controls)
	_add_control_button(controls, "▲", Vector2(90, 8), Vector2(60, 48), Vector2.UP)
	_add_control_button(controls, "◀", Vector2(25, 65), Vector2(60, 48), Vector2.LEFT)
	_add_control_button(controls, "▼", Vector2(90, 65), Vector2(60, 48), Vector2.DOWN)
	_add_control_button(controls, "▶", Vector2(155, 65), Vector2(60, 48), Vector2.RIGHT)
	var eat := Button.new()
	eat.text = "MAKAN"
	eat.position = Vector2(20, 130)
	eat.size = Vector2(95, 48)
	eat.pressed.connect(_eat)
	controls.add_child(eat)
	var drink := Button.new()
	drink.text = "MINUM"
	drink.position = Vector2(125, 130)
	drink.size = Vector2(95, 48)
	drink.pressed.connect(_drink)
	controls.add_child(drink)
	_update_stats()

func _add_control_button(parent: Control, text_value: String, pos: Vector2, button_size: Vector2, direction: Vector2) -> void:
	var button := Button.new()
	button.text = text_value
	button.position = pos
	button.size = button_size
	button.pressed.connect(_move_player.bind(direction))
	parent.add_child(button)

func _move_player(direction: Vector2) -> void:
	player_position += direction * 34.0 * float(selected_animal.speed)
	player_position.x = clampf(player_position.x, 35, 1245)
	player_position.y = clampf(player_position.y, 210, 680)
	var marker := game_layer.get_node_or_null("PlayerMarker")
	if marker:
		marker.position = player_position
	hunger = maxf(0.0, hunger - 0.4)
	thirst = maxf(0.0, thirst - 0.5)
	_update_stats()

func _eat() -> void:
	hunger = minf(100.0, hunger + 28.0)
	_show_status("Kamu menemukan makanan. Energi bertahan meningkat.")
	_update_stats()

func _drink() -> void:
	thirst = minf(100.0, thirst + 32.0)
	_show_status("Kamu minum air bersih.")
	_update_stats()

func _update_stats() -> void:
	if stats_label:
		stats_label.text = "Lapar: %d%%    Haus: %d%%    Energi: %d%%\nUsia: %s" % [roundi(hunger), roundi(thirst), roundi(energy), AGE_STAGES[age_stage]]

func _show_status(message: String) -> void:
	if not is_instance_valid(status_label):
		status_label = _make_label("", 17)
		status_label.position = Vector2(470, 30)
		status_label.size = Vector2(780, 45)
		add_child(status_label)
	status_label.text = message

func _make_panel(pos: Vector2, panel_size: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = panel_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101d19")
	style.bg_color.a = 0.94
	style.border_color = Color("#91a88e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#f2f5e9"))
	return label
