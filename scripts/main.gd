extends Control

# Gameplay foundation milestone.
# Art is deliberately kept separate: the current repository contains no licensed
# character sprites or background assets yet. These shapes are temporary collision
# and layout guides, not final character art.

const WORLD_WIDTH := 1280.0
const WORLD_HEIGHT := 720.0
const FLOOR_Y := 520.0
const PLAYER_SPEED := 300.0
const INTERACTION_DISTANCE := 118.0
const EDGE_MARGIN := 22.0

const AREA_NAMES := ["夏日村庄", "林间小路", "海边栈道"]
const AREA_LINKS := {
    0: {"left": -1, "right": 1},
    1: {"left": 0, "right": 2},
    2: {"left": 1, "right": -1}
}
const NPC_POSITIONS := [Vector2(850.0, FLOOR_Y), Vector2(420.0, FLOOR_Y), Vector2(900.0, FLOOR_Y)]
const DIALOGUE := [
    ["莉奈：早上好。今天的村子很热闹呢。", "莉奈：沿着右边的小路走，就能到林间小路。", "莉奈：有空的话，再来找我聊聊天吧。"],
    ["莉奈：这里比村子里安静多了。", "莉奈：沿着小路继续走，可以听见海浪声。"],
    ["莉奈：海风很舒服。我们慢慢走吧。", "莉奈：天色还早，不用急着回去。"]
]

var player_position := Vector2(280.0, FLOOR_Y)
var current_area := 0
var dialogue_index := 0
var active_touch_sides: Dictionary = {}
var world_layer: Control
var player_visual: ColorRect
var npc_visual: ColorRect
var area_label: Label
var dialogue_label: Label
var interaction_hint: Label
var talk_button: Button
var transition_lock := false
var facing_right := true
var ui_blockers: Array[Control] = []

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_ui()
    _refresh_world()
    _update_interaction_ui()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if _is_touch_over_ui(event.position):
                return
            active_touch_sides[event.index] = event.position.x >= get_viewport_rect().size.x * 0.5
        else:
            active_touch_sides.erase(event.index)
    elif event is InputEventScreenDrag:
        if active_touch_sides.has(event.index):
            if _is_touch_over_ui(event.position):
                active_touch_sides.erase(event.index)
            else:
                active_touch_sides[event.index] = event.position.x >= get_viewport_rect().size.x * 0.5

func _process(delta: float) -> void:
    if transition_lock:
        return

    var direction := 0.0
    for is_right in active_touch_sides.values():
        direction += 1.0 if is_right else -1.0

    if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
        direction -= 1.0
    if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
        direction += 1.0

    direction = clampf(direction, -1.0, 1.0)
    if not is_zero_approx(direction):
        facing_right = direction > 0.0
        player_position.x += direction * PLAYER_SPEED * delta
        player_position.x = clampf(player_position.x, 0.0, WORLD_WIDTH)
        _update_player_visual()

    _check_area_edge()
    _update_interaction_ui()

func _build_ui() -> void:
    var background := ColorRect.new()
    background.color = Color("#b9d8c4")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    world_layer = Control.new()
    world_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(world_layer)

    var top_panel := ColorRect.new()
    top_panel.color = Color(0.08, 0.15, 0.18, 0.82)
    top_panel.position = Vector2(24, 18)
    top_panel.size = Vector2(1232, 66)
    add_child(top_panel)
    ui_blockers.append(top_panel)

    area_label = Label.new()
    area_label.position = Vector2(48, 26)
    area_label.size = Vector2(700, 50)
    area_label.add_theme_font_size_override("font_size", 30)
    area_label.add_theme_color_override("font_color", Color.WHITE)
    add_child(area_label)
    ui_blockers.append(area_label)

    var dialogue_panel := ColorRect.new()
    dialogue_panel.color = Color(1, 1, 1, 0.9)
    dialogue_panel.position = Vector2(24, 548)
    dialogue_panel.size = Vector2(900, 148)
    add_child(dialogue_panel)
    ui_blockers.append(dialogue_panel)

    dialogue_label = Label.new()
    dialogue_label.position = Vector2(44, 565)
    dialogue_label.size = Vector2(860, 112)
    dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialogue_label.add_theme_font_size_override("font_size", 24)
    dialogue_label.add_theme_color_override("font_color", Color("#18252b"))
    dialogue_label.text = "欢迎来到夏日乡间物语。按住屏幕左半边或右半边移动。走到地图边缘会自动进入相邻区域。"
    add_child(dialogue_label)
    ui_blockers.append(dialogue_label)

    interaction_hint = Label.new()
    interaction_hint.position = Vector2(930, 520)
    interaction_hint.size = Vector2(320, 42)
    interaction_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    interaction_hint.add_theme_font_size_override("font_size", 20)
    interaction_hint.add_theme_color_override("font_color", Color("#20302a"))
    add_child(interaction_hint)
    ui_blockers.append(interaction_hint)

    talk_button = Button.new()
    talk_button.text = "与莉奈交谈"
    talk_button.position = Vector2(970, 570)
    talk_button.size = Vector2(270, 76)
    talk_button.add_theme_font_size_override("font_size", 23)
    talk_button.pressed.connect(_talk_to_npc)
    add_child(talk_button)
    ui_blockers.append(talk_button)

func _is_touch_over_ui(point: Vector2) -> bool:
    for control in ui_blockers:
        if is_instance_valid(control) and control.visible and control.get_global_rect().has_point(point):
            return true
    return false

func _refresh_world() -> void:
    area_label.text = "☀ " + AREA_NAMES[current_area]
    for child in world_layer.get_children():
        child.queue_free()

    var sky := ColorRect.new()
    sky.position = Vector2.ZERO
    sky.size = Vector2(WORLD_WIDTH, FLOOR_Y)
    sky.color = [Color("#b9d8e8"), Color("#b8cfc4"), Color("#a9c8d5")][current_area]
    world_layer.add_child(sky)

    var distant_hill := Polygon2D.new()
    distant_hill.polygon = PackedVector2Array([
        Vector2(0, 410), Vector2(170, 300), Vector2(360, 390),
        Vector2(590, 280), Vector2(820, 390), Vector2(1050, 295),
        Vector2(1280, 390), Vector2(1280, FLOOR_Y), Vector2(0, FLOOR_Y)
    ])
    distant_hill.color = [Color("#8eae91"), Color("#789b83"), Color("#7da8b0")][current_area]
    world_layer.add_child(distant_hill)

    var ground := ColorRect.new()
    ground.position = Vector2(0, FLOOR_Y)
    ground.size = Vector2(WORLD_WIDTH, WORLD_HEIGHT - FLOOR_Y)
    ground.color = [Color("#719c68"), Color("#648a70"), Color("#c7b88f")][current_area]
    world_layer.add_child(ground)

    for i in range(7):
        var tree := Polygon2D.new()
        var x := 55.0 + float(i) * 190.0
        tree.polygon = PackedVector2Array([
            Vector2(x, 390), Vector2(x + 42, 260), Vector2(x + 84, 390)
        ])
        tree.color = Color("#477b56") if current_area != 2 else Color("#547e82")
        world_layer.add_child(tree)

    var npc := ColorRect.new()
    npc.position = NPC_POSITIONS[current_area] - Vector2(22, 86)
    npc.size = Vector2(44, 86)
    npc.color = Color("#e8a4b8")
    npc_visual = npc
    world_layer.add_child(npc)

    var player := ColorRect.new()
    player.position = player_position - Vector2(22, 86)
    player.size = Vector2(44, 86)
    player.color = Color("#e5c7a8")
    player_visual = player
    world_layer.add_child(player)

    # The floor line is the side-view movement plane.
    var floor_line := ColorRect.new()
    floor_line.position = Vector2(0, FLOOR_Y)
    floor_line.size = Vector2(WORLD_WIDTH, 3)
    floor_line.color = Color("#435b43")
    world_layer.add_child(floor_line)

func _update_player_visual() -> void:
    if is_instance_valid(player_visual):
        player_visual.position.x = player_position.x - 22.0
        player_visual.scale.x = 1.0 if facing_right else -1.0

func _distance_to_npc() -> float:
    return absf(player_position.x - NPC_POSITIONS[current_area].x)

func _update_interaction_ui() -> void:
    var nearby := _distance_to_npc() <= INTERACTION_DISTANCE
    talk_button.visible = nearby
    interaction_hint.text = "靠近莉奈后才能交谈" if not nearby else "已进入互动范围"
    interaction_hint.visible = true

func _talk_to_npc() -> void:
    if _distance_to_npc() > INTERACTION_DISTANCE:
        dialogue_label.text = "离莉奈太远了。再走近一些才能交谈。"
        return
    var lines: Array = DIALOGUE[current_area]
    dialogue_label.text = lines[dialogue_index % lines.size()]
    dialogue_index += 1

func _check_area_edge() -> void:
    if transition_lock:
        return
    var side := ""
    if player_position.x >= WORLD_WIDTH - EDGE_MARGIN:
        side = "right"
    elif player_position.x <= EDGE_MARGIN:
        side = "left"
    if side.is_empty():
        return

    var next_area: int = AREA_LINKS[current_area][side]
    if next_area < 0:
        player_position.x = WORLD_WIDTH - EDGE_MARGIN if side == "right" else EDGE_MARGIN
        _update_player_visual()
        return
    _transition_to_area(next_area, side)

func _transition_to_area(next_area: int, entered_from: String) -> void:
    transition_lock = true
    current_area = next_area
    dialogue_index = 0
    player_position.x = EDGE_MARGIN + 8.0 if entered_from == "right" else WORLD_WIDTH - EDGE_MARGIN - 8.0
    _refresh_world()
    _update_interaction_ui()
    dialogue_label.text = "你走进了「" + AREA_NAMES[current_area] + "」。"
    var tween := create_tween()
    modulate.a = 0.65
    tween.tween_property(self, "modulate:a", 1.0, 0.22)
    tween.finished.connect(func(): transition_lock = false)
