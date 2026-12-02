@tool
extends EditorPlugin

# ==========================================
# PLUGIN: Node Editor Pro
# AUTHOR: KeletBladeDev
# DESCRIPTION: A professional single-node inspector for Godot
# ==========================================

var main_panel: Control
var info_label: Label
var rename_input: LineEdit
var hide_button: Button
var scale_x_spin: SpinBox
var scale_y_spin: SpinBox
var skew_spin: SpinBox
var rotation_spin: SpinBox
var move_step_spin: SpinBox
var current_node: Node = null
var is_updating_ui: bool = false

var last_position: Vector2 = Vector2.ZERO
var last_scale: Vector2 = Vector2.ONE
var last_skew: float = 0.0
var last_rotation: float = 0.0

func _enter_tree() -> void:
	main_panel = Panel.new()
	main_panel.name = "Node Editor Pro"
	
	var scroll = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_panel.add_child(scroll)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.offset_left = 15
	vbox.offset_top = 15
	vbox.offset_right = -15
	vbox.offset_bottom = -15
	vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox)
	
	var title = Label.new()
	title.text = "Node Editor Pro by KeletBladeDev"
	vbox.add_child(title)
	
	info_label = Label.new()
	info_label.text = "Select a node in the editor..."
	vbox.add_child(info_label)
	
	var name_container = HBoxContainer.new()
	name_container.add_theme_constant_override("separation", 10)
	
	rename_input = LineEdit.new()
	rename_input.placeholder_text = "New name and press Enter..."
	rename_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rename_input.text_submitted.connect(_on_rename_text_submitted)
	name_container.add_child(rename_input)
	
	hide_button = Button.new()
	hide_button.text = "Hide"
	hide_button.pressed.connect(_on_toggle_visible)
	name_container.add_child(hide_button)
	
	vbox.add_child(name_container)
	vbox.add_child(HSeparator.new())
	
	var scale_container = HBoxContainer.new()
	scale_container.add_theme_constant_override("separation", 10)
	var scale_label = Label.new()
	scale_label.text = "Scale (X / Y):"
	scale_container.add_child(scale_label)
	
	scale_x_spin = SpinBox.new()
	scale_x_spin.min_value = 0.1
	scale_x_spin.max_value = 100.0
	scale_x_spin.step = 0.1
	scale_x_spin.value = 1.0
	scale_x_spin.value_changed.connect(_on_scale_changed)
	scale_container.add_child(scale_x_spin)
	
	scale_y_spin = SpinBox.new()
	scale_y_spin.min_value = 0.1
	scale_y_spin.max_value = 100.0
	scale_y_spin.step = 0.1
	scale_y_spin.value = 1.0
	scale_y_spin.value_changed.connect(_on_scale_changed)
	scale_container.add_child(scale_y_spin)
	vbox.add_child(scale_container)
	
	var skew_container = HBoxContainer.new()
	skew_container.add_theme_constant_override("separation", 10)
	var skew_label = Label.new()
	skew_label.text = "Skew:"
	skew_container.add_child(skew_label)
	
	skew_spin = SpinBox.new()
	skew_spin.min_value = -1.6
	skew_spin.max_value = 1.6
	skew_spin.step = 0.01
	skew_spin.value = 0.0
	skew_spin.value_changed.connect(_on_skew_changed)
	skew_container.add_child(skew_spin)
	
	var btn_skew_minus = Button.new()
	btn_skew_minus.text = "-0.1"
	btn_skew_minus.pressed.connect(func(): _adjust_skew(-0.1))
	skew_container.add_child(btn_skew_minus)
	
	var btn_skew_plus = Button.new()
	btn_skew_plus.text = "+0.1"
	btn_skew_plus.pressed.connect(func(): _adjust_skew(0.1))
	skew_container.add_child(btn_skew_plus)
	
	vbox.add_child(skew_container)
	
	var rotation_container = HBoxContainer.new()
	rotation_container.add_theme_constant_override("separation", 10)
	var rotation_label = Label.new()
	rotation_label.text = "Rotation (°):"
	rotation_container.add_child(rotation_label)
	
	rotation_spin = SpinBox.new()
	rotation_spin.min_value = -360.0
	rotation_spin.max_value = 360.0
	rotation_spin.step = 1.0
	rotation_spin.value = 0.0
	rotation_spin.value_changed.connect(_on_rotation_changed)
	rotation_container.add_child(rotation_spin)
	
	var btn_rot_minus = Button.new()
	btn_rot_minus.text = "-15°"
	btn_rot_minus.pressed.connect(func(): _adjust_rotation(-15.0))
	rotation_container.add_child(btn_rot_minus)
	
	var btn_rot_plus = Button.new()
	btn_rot_plus.text = "+15°"
	btn_rot_plus.pressed.connect(func(): _adjust_rotation(15.0))
	rotation_container.add_child(btn_rot_plus)
	
	vbox.add_child(rotation_container)
	
	vbox.add_child(HSeparator.new())
	
	var step_container = HBoxContainer.new()
	var step_label = Label.new()
	step_label.text = "Step (px):"
	step_container.add_child(step_label)
	
	move_step_spin = SpinBox.new()
	move_step_spin.min_value = 0.1
	move_step_spin.max_value = 500.0
	move_step_spin.step = 0.1
	move_step_spin.value = 1.0
	step_container.add_child(move_step_spin)
	vbox.add_child(step_container)
	
	var move_buttons_container = HBoxContainer.new()
	move_buttons_container.add_theme_constant_override("separation", 5)
	
	var btn_left = Button.new()
	btn_left.text = "← Left"
	btn_left.pressed.connect(func(): _move_node(Vector2(-1, 0)))
	move_buttons_container.add_child(btn_left)
	
	var btn_right = Button.new()
	btn_right.text = "Right →"
	btn_right.pressed.connect(func(): _move_node(Vector2(1, 0)))
	move_buttons_container.add_child(btn_right)
	
	var btn_up = Button.new()
	btn_up.text = "↑ Up"
	btn_up.pressed.connect(func(): _move_node(Vector2(0, -1)))
	move_buttons_container.add_child(btn_up)
	
	var btn_down = Button.new()
	btn_down.text = "↓ Down"
	btn_down.pressed.connect(func(): _move_node(Vector2(0, 1)))
	move_buttons_container.add_child(btn_down)
	
	vbox.add_child(move_buttons_container)
	
	add_control_to_bottom_panel(main_panel, "Node Editor Pro")
	EditorInterface.get_selection().selection_changed.connect(_on_editor_selection_changed)
	print("Plugin 'Node Editor Pro' initialized by KeletBladeDev.")

func _exit_tree() -> void:
	if main_panel:
		remove_control_from_bottom_panel(main_panel)
		main_panel.queue_free()
		main_panel = null

func _process(_delta: float) -> void:
	if not current_node or is_updating_ui:
		return
		
	if current_node is Node2D or current_node is Control:
		var current_pos = current_node.position
		var current_scale = current_node.scale
		var current_skew = current_node.skew if current_node is Node2D else 0.0
		var current_rot = current_node.rotation if current_node is Node2D else 0.0
		
		if current_pos != last_position or current_scale != last_scale or current_skew != last_skew or current_rot != last_rotation:
			is_updating_ui = true
			scale_x_spin.value = current_scale.x
			scale_y_spin.value = current_scale.y
			if current_node is Node2D:
				skew_spin.value = current_skew
				rotation_spin.value = rad_to_deg(current_rot)
			
			var rot_degrees = rad_to_deg(current_rot) if current_node is Node2D else 0.0
			info_label.text = "Node: %s\nType: %s\nPos: %s | Scale: %s | Rot: %.1f°" % [current_node.name, current_node.get_class(), str(current_pos), str(current_scale), rot_degrees]
			
			last_position = current_pos
			last_scale = current_scale
			last_skew = current_skew
			last_rotation = current_rot
			is_updating_ui = false

func _on_editor_selection_changed() -> void:
	var selected_nodes = EditorInterface.get_selection().get_selected_nodes()
	
	if selected_nodes.is_empty():
		info_label.text = "No node selected."
		rename_input.text = ""
		rename_input.editable = false
		hide_button.disabled = true
		current_node = null
		return
	
	current_node = selected_nodes[0]
	var node_name = current_node.name
	var node_type = current_node.get_class()
	var extra_info = ""
	
	rename_input.editable = true
	hide_button.disabled = false
	
	if "visible" in current_node:
		hide_button.text = "Hide" if current_node.visible else "Show"
	
	is_updating_ui = true
	if current_node is Node2D:
		var rot_degrees = rad_to_deg(current_node.rotation)
		extra_info = "\nPos: %s | Scale: %s | Rot: %.1f°" % [str(current_node.position), str(current_node.scale), rot_degrees]
		
		scale_x_spin.value = current_node.scale.x
		scale_y_spin.value = current_node.scale.y
		skew_spin.value = current_node.skew
		rotation_spin.value = rot_degrees
		
		scale_x_spin.editable = true
		scale_y_spin.editable = true
		skew_spin.editable = true
		rotation_spin.editable = true
		
		last_position = current_node.position
		last_scale = current_node.scale
		last_skew = current_node.skew
		last_rotation = current_node.rotation
		
	elif current_node is Control:
		extra_info = "\nUI Pos: " + str(current_node.position) + " | Scale: " + str(current_node.scale)
		scale_x_spin.value = current_node.scale.x
		scale_y_spin.value = current_node.scale.y
		scale_x_spin.editable = true
		scale_y_spin.editable = true
		skew_spin.editable = false
		rotation_spin.editable = false
		skew_spin.value = 0.0
		rotation_spin.value = 0.0
		
		last_position = current_node.position
		last_scale = current_node.scale
	else:
		extra_info = "\nThis node does not use 2D properties."
		scale_x_spin.editable = false
		scale_y_spin.editable = false
		skew_spin.editable = false
		rotation_spin.editable = false
	is_updating_ui = false
	
	info_label.text = "Node: %s\nType: %s%s" % [node_name, node_type, extra_info]
	rename_input.text = String(node_name)

func _on_toggle_visible() -> void:
	if current_node and "visible" in current_node:
		current_node.visible = !current_node.visible
		hide_button.text = "Hide" if current_node.visible else "Show"
		_on_editor_selection_changed()

func _move_node(direction: Vector2) -> void:
	if not current_node:
		return
	var step = move_step_spin.value
	if current_node is Node2D or current_node is Control:
		current_node.position += direction * step
		_on_editor_selection_changed()

func _adjust_skew(amount: float) -> void:
	if current_node is Node2D:
		current_node.skew += amount
		skew_spin.value = current_node.skew
		_on_editor_selection_changed()

func _adjust_rotation(degrees: float) -> void:
	if current_node is Node2D:
		var current_degrees = rad_to_deg(current_node.rotation)
		current_node.rotation = deg_to_rad(current_degrees + degrees)
		rotation_spin.value = rad_to_deg(current_node.rotation)
		_on_editor_selection_changed()

func _on_scale_changed(_value: float) -> void:
	if is_updating_ui or not current_node:
		return
	if current_node is Node2D or current_node is Control:
		current_node.scale = Vector2(scale_x_spin.value, scale_y_spin.value)
		_on_editor_selection_changed()

func _on_skew_changed(new_skew: float) -> void:
	if is_updating_ui or not current_node:
		return
	if current_node is Node2D:
		current_node.skew = new_skew
		_on_editor_selection_changed()

func _on_rotation_changed(new_rotation_degrees: float) -> void:
	if is_updating_ui or not current_node:
		return
	if current_node is Node2D:
		current_node.rotation = deg_to_rad(new_rotation_degrees)
		_on_editor_selection_changed()

func _on_rename_text_submitted(new_name: String) -> void:
	if current_node and new_name != "":
		current_node.name = new_name
		_on_editor_selection_changed()
