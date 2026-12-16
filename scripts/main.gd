extends Control

const VIEW_W := 1280.0
const VIEW_H := 720.0

var player_position := Vector2(600, 420)
var current_area := 0
var dialogue_index := 0
var active_touch_sides: Dictionary = {}
var two_finger_start_time := 0.0
var touch_count := 0

var area_names := ["夏日村庄", "林间小路"]
var dialogue_lines := [
    "莉奈：早上好！今天也一起去村里逛逛吧？",
    "莉奈：前面的路通向林间小路，听说那里很凉快。",
    "莉奈：等熟悉这里以后，还会有更多地方开放哦。"
]

var world_layer: Control
var player: ColorRect
var area_label: Label
var dialogue_label: Label
var npc_button: Button
var back_overlay: ColorRect

func _ready() -> void:
    _build_ui()
    _refresh_world()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            active_touch_sides[event.index] = event.position.x < size.x * 0.5
            touch_count = active_touch_sides.size()
            if touch_count >= 2:
                two_finger_start_time = Time.get_ticks_msec() / 1000.0
        else:
            active_touch_sides.erase(event.index)
            touch_count = active_touch_sides.size()
            if touch_count == 0 and two_finger_start_time > 0.0:
                var held := Time.get_ticks_msec() / 1000.0 - two_finger_start_time
                if held < 0.45:
                    _show_back_confirmation()
                two_finger_start_time = 0.0

func _process(delta: float) -> void:
    if active_touch_sides.is_empty() or touch_count >= 2:
        return

    var move_dir := 0.0
    for is_left in active_touch_sides.values():
        move_dir += -1.0 if is_left else 1.0

    player_position.x = clampf(player_position.x + move_dir * 310.0 * delta, 24.0, 1190.0)
    if is_instance_valid(player):
        player.position.x = player_position.x

func _build_ui() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var bg := ColorRect.new()
    bg.color = Color("#b9d8c4")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    world_layer = Control.new()
    world_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(world_layer)

    var top := ColorRect.new()
    top.color = Color(0.08, 0.15, 0.18, 0.78)
    top.position = Vector2(24, 18)
    top.size = Vector2(1232, 66)
    add_child(top)

    area_label = Label.new()
    area_label.position = Vector2(48, 26)
    area_label.size = Vector2(700, 50)
    area_label.add_theme_font_size_override("font_size", 30)
    area_label.add_theme_color_override("font_color", Color.WHITE)
    add_child(area_label)

    dialogue_label = Label.new()
    dialogue_label.position = Vector2(42, 548)
    dialogue_label.size = Vector2(850, 125)
    dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialogue_label.add_theme_font_size_override("font_size", 24)
    dialogue_label.add_theme_color_override("font_color", Color("#18252b"))
    dialogue_label.text = "欢迎来到夏日村庄。按住屏幕左半边向左走，按住右半边向右走。"
    add_child(dialogue_label)

    var dialogue_panel := ColorRect.new()
    dialogue_panel.color = Color(1, 1, 1, 0.84)
    dialogue_panel.position = Vector2(24, 530)
    dialogue_panel.size = Vector2(900, 165)
    dialogue_panel.z_index = -1
    add_child(dialogue_panel)

    npc_button = _make_button("与莉奈交谈", Vector2(970, 520), Vector2(270, 68))
    npc_button.pressed.connect(_talk_to_npc)
    _make_button("切换地点", Vector2(970, 610), Vector2(270, 68)).pressed.connect(_change_area)

func _make_button(caption: String, pos: Vector2, dimensions: Vector2) -> Button:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.size = dimensions
    b.add_theme_font_size_override("font_size", 23)
    add_child(b)
    return b

func _refresh_world() -> void:
    area_label.text = "☀ " + area_names[current_area]

    for child in world_layer.get_children():
        child.queue_free()

    var ground := ColorRect.new()
    ground.position = Vector2(0, 330)
    ground.size = Vector2(VIEW_W, 390)
    ground.color = Color("#7eae78") if current_area == 0 else Color("#668e72")
    world_layer.add_child(ground)

    var path := ColorRect.new()
    path.position = Vector2(520, 330)
    path.size = Vector2(230, 390)
    path.color = Color("#d7c49a")
    world_layer.add_child(path)

    for i in range(8):
        var tree := ColorRect.new()
        tree.position = Vector2(35 + i * 165, 190 + (i % 2) * 45)
        tree.size = Vector2(92, 190)
        tree.color = Color("#477b56")
        world_layer.add_child(tree)

    player = ColorRect.new()
    player.position = player_position
    player.size = Vector2(48, 86)
    player.color = Color("#f2c6a0")
    world_layer.add_child(player)

    var npc := ColorRect.new()
    npc.position = Vector2(850, 390)
    npc.size = Vector2(48, 86)
    npc.color = Color("#e8a4b8")
    world_layer.add_child(npc)

func _talk_to_npc() -> void:
    dialogue_label.text = dialogue_lines[dialogue_index]
    dialogue_index = (dialogue_index + 1) % dialogue_lines.size()

func _change_area() -> void:
    current_area = (current_area + 1) % area_names.size()
    player_position = Vector2(600, 420)
    _refresh_world()
    dialogue_label.text = "你来到了" + area_names[current_area] + "。新的故事会在这里慢慢展开。"

func _show_back_confirmation() -> void:
    if is_instance_valid(back_overlay):
        back_overlay.queue_free()

    back_overlay = ColorRect.new()
    back_overlay.color = Color(0, 0, 0, 0.72)
    back_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    back_overlay.z_index = 10
    add_child(back_overlay)

    var panel := ColorRect.new()
    panel.color = Color("#f3eee3")
    panel.position = Vector2(390, 230)
    panel.size = Vector2(500, 250)
    back_overlay.add_child(panel)

    var msg := Label.new()
    msg.text = "要返回标题/退出游戏吗？"
    msg.position = Vector2(425, 260)
    msg.size = Vector2(430, 60)
    msg.add_theme_font_size_override("font_size", 28)
    msg.add_theme_color_override("font_color", Color("#222222"))
    back_overlay.add_child(msg)

    var yes := Button.new()
    yes.text = "退出游戏"
    yes.position = Vector2(445, 370)
    yes.size = Vector2(170, 65)
    yes.pressed.connect(func(): get_tree().quit())
    back_overlay.add_child(yes)

    var no := Button.new()
    no.text = "继续游戏"
    no.position = Vector2(665, 370)
    no.size = Vector2(170, 65)
    no.pressed.connect(func(): back_overlay.queue_free())
    back_overlay.add_child(no)
