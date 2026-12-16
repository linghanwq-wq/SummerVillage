extends Control

const WORLD_WIDTH := 1280.0
const WORLD_HEIGHT := 720.0
const FLOOR_Y := 535.0
const PLAYER_SPEED := 310.0
const INTERACTION_DISTANCE := 150.0
const EDGE_MARGIN := 28.0
const AREA_NAMES := ["夏日村庄", "林间小路", "海边栈道"]
const NPC_POSITIONS := [Vector2(900, FLOOR_Y), Vector2(620, FLOOR_Y), Vector2(860, FLOOR_Y)]
const AREA_COLORS := [Color("#9bc9e8"), Color("#9bbba8"), Color("#80c5d6")]
const DIALOGUE := [
    ["莉奈：早上好！今天的阳光真舒服。", "莉奈：村口的风车最近总是吱呀吱呀地响。", "莉奈：你愿意陪我去海边散散步吗？", "莉奈：谢谢你一直陪着我。和你在一起很安心。"],
    ["莉奈：树林里有好多鸟叫声。", "莉奈：慢一点走吧，我想多看看这里的风景。", "莉奈：听说前面有一条通往海边的小路。"],
    ["莉奈：终于到海边了！", "莉奈：看，远处的灯塔。傍晚的时候会亮起来。", "莉奈：下次我们再一起来看日落，好吗？"]
]

var player_position := Vector2(270, FLOOR_Y)
var current_area := 0
var dialogue_index := 0
var active_touches: Dictionary = {}
var world_layer: Control
var player_art: Node2D
var npc_art: Node2D
var area_label: Label
var dialogue_label: Label
var hint_label: Label
var talk_button: Button
var action_button: Button
var left_zone: ColorRect
var right_zone: ColorRect
var transition_lock := false
var facing_right := true
var affection := 0
var shells := 0
var quest_step := 0
var ui_blockers: Array[Control] = []
var ambient_time := 0.0

class GirlArt extends Node2D:
    var is_player := false
    var look_right := true
    var walking := false
    var phase := 0.0
    var hair_color := Color("#49313d")
    var dress_color := Color("#83b9e8")

    func _process(delta: float) -> void:
        phase += delta * (8.0 if walking else 2.0)
        queue_redraw()

    func _draw() -> void:
        var bob := sin(phase) * (4.0 if walking else 1.8)
        # soft ground shadow
        draw_ellipse(Vector2(0, -3), Vector2(33, 7), Color(0.12, 0.19, 0.16, 0.22))
        # legs and shoes
        draw_line(Vector2(-9, -44+bob), Vector2(-12+sin(phase)*3, -8), Color("#f2c5ad"), 11, true)
        draw_line(Vector2(9, -44+bob), Vector2(13-sin(phase)*3, -8), Color("#f2c5ad"), 11, true)
        draw_line(Vector2(-12, -8), Vector2(-19, -5), Color("#654a42"), 10, true)
        draw_line(Vector2(13, -8), Vector2(20, -5), Color("#654a42"), 10, true)
        # skirt
        var skirt := PackedVector2Array([Vector2(-18,-91+bob),Vector2(18,-91+bob),Vector2(28,-45+bob),Vector2(-27,-45+bob)])
        draw_colored_polygon(skirt, dress_color)
        draw_polyline(PackedVector2Array([Vector2(-27,-45+bob),Vector2(28,-45+bob)]), Color("#f4f2ed"), 3, true)
        # blouse and arms
        draw_colored_polygon(PackedVector2Array([Vector2(-15,-137+bob),Vector2(15,-137+bob),Vector2(19,-88+bob),Vector2(-19,-88+bob)]), Color("#fff7ef"))
        draw_line(Vector2(-15,-126+bob), Vector2(-23,-91+bob), Color("#f0c1a9"), 8, true)
        draw_line(Vector2(15,-126+bob), Vector2(22,-94+bob), Color("#f0c1a9"), 8, true)
        # neck and face
        draw_rect(Rect2(-5,-148+bob,10,15), Color("#f1c5ae"))
        draw_circle(Vector2(0,-163+bob), 24, Color("#f4cdb9"))
        # hair back + side locks
        draw_circle(Vector2(0,-171+bob), 27, hair_color)
        draw_colored_polygon(PackedVector2Array([Vector2(-24,-178+bob),Vector2(-27,-133+bob),Vector2(-17,-111+bob),Vector2(-12,-157+bob)]), hair_color)
        draw_colored_polygon(PackedVector2Array([Vector2(23,-178+bob),Vector2(28,-132+bob),Vector2(17,-112+bob),Vector2(13,-157+bob)]), hair_color)
        # fringe
        draw_colored_polygon(PackedVector2Array([Vector2(-23,-177+bob),Vector2(-15,-192+bob),Vector2(4,-193+bob),Vector2(23,-178+bob),Vector2(13,-171+bob),Vector2(4,-179+bob),Vector2(-7,-170+bob),Vector2(-16,-178+bob)]), hair_color)
        # eyes, blush, smile
        draw_circle(Vector2(-9,-164+bob), 3.5, Color("#665078"))
        draw_circle(Vector2(9,-164+bob), 3.5, Color("#665078"))
        draw_circle(Vector2(-14,-155+bob), 3, Color(1,0.56,0.56,0.35))
        draw_circle(Vector2(14,-155+bob), 3, Color(1,0.56,0.56,0.35))
        draw_arc(Vector2(0,-157+bob), 5, 0.25, 2.9, 12, Color("#a95f66"), 1.5, true)
        # hair ribbon
        draw_colored_polygon(PackedVector2Array([Vector2(-18,-181+bob),Vector2(-37,-192+bob),Vector2(-32,-174+bob),Vector2(-18,-173+bob)]), Color("#a9d7f4"))
        draw_colored_polygon(PackedVector2Array([Vector2(-18,-181+bob),Vector2(-31,-162+bob),Vector2(-35,-179+bob)]), Color("#a9d7f4"))
        # collar
        draw_colored_polygon(PackedVector2Array([Vector2(-8,-137+bob),Vector2(0,-127+bob),Vector2(8,-137+bob),Vector2(0,-142+bob)]), Color("#d9eafa"))

func _ready() -> void:
    _build_ui()
    _refresh_world()
    _update_interaction_ui()
    _load_progress()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if _is_touch_over_ui(event.position):
                return
            active_touches[event.index] = event.position.x < get_viewport_rect().size.x * 0.5
        else:
            active_touches.erase(event.index)
    elif event is InputEventScreenDrag and active_touches.has(event.index):
        if _is_touch_over_ui(event.position):
            active_touches.erase(event.index)
        else:
            active_touches[event.index] = event.position.x < get_viewport_rect().size.x * 0.5

func _process(delta: float) -> void:
    ambient_time += delta
    if transition_lock:
        return
    var direction := 0.0
    for is_left in active_touches.values():
        direction += -1.0 if is_left else 1.0
    if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
        direction -= 1.0
    if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
        direction += 1.0
    direction = clampf(direction, -1.0, 1.0)
    if not is_zero_approx(direction):
        facing_right = direction > 0
        player_position.x = clampf(player_position.x + direction * PLAYER_SPEED * delta, 0, WORLD_WIDTH)
        _update_player_visual()
    if is_instance_valid(player_art):
        player_art.walking = not is_zero_approx(direction)
        player_art.look_right = facing_right
    _check_area_edge()
    _update_interaction_ui()

func _build_ui() -> void:
    world_layer = Control.new()
    world_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(world_layer)

    var top := Panel.new()
    top.position = Vector2(22, 16)
    top.size = Vector2(1236, 62)
    top.add_theme_stylebox_override("panel", _panel_style(Color(0.08,0.16,0.2,0.78), 18))
    add_child(top)
    area_label = Label.new()
    area_label.position = Vector2(44, 23)
    area_label.size = Vector2(650, 48)
    area_label.add_theme_font_size_override("font_size", 29)
    area_label.add_theme_color_override("font_color", Color.WHITE)
    add_child(area_label)
    var status := Label.new()
    status.name = "StatusLabel"
    status.position = Vector2(900, 27)
    status.size = Vector2(330, 40)
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    status.add_theme_font_size_override("font_size", 21)
    status.add_theme_color_override("font_color", Color("#fff2d8"))
    status.text = "♡ 0     贝壳 0"
    add_child(status)

    var panel := Panel.new()
    panel.position = Vector2(22, 552)
    panel.size = Vector2(1236, 146)
    panel.add_theme_stylebox_override("panel", _panel_style(Color(0.98,0.97,0.91,0.94), 20))
    add_child(panel)
    dialogue_label = Label.new()
    dialogue_label.position = Vector2(48, 570)
    dialogue_label.size = Vector2(850, 105)
    dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialogue_label.add_theme_font_size_override("font_size", 24)
    dialogue_label.add_theme_color_override("font_color", Color("#263642"))
    dialogue_label.text = "夏日村庄：按住屏幕左右两侧移动。靠近莉奈后，点击交谈。"
    add_child(dialogue_label)

    hint_label = Label.new()
    hint_label.position = Vector2(910, 558)
    hint_label.size = Vector2(300, 30)
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.add_theme_font_size_override("font_size", 17)
    hint_label.add_theme_color_override("font_color", Color("#536a72"))
    add_child(hint_label)
    talk_button = Button.new()
    talk_button.text = "和莉奈聊天"
    talk_button.position = Vector2(930, 598)
    talk_button.size = Vector2(280, 62)
    talk_button.add_theme_font_size_override("font_size", 23)
    talk_button.pressed.connect(_talk_to_npc)
    add_child(talk_button)

    action_button = Button.new()
    action_button.text = "拾取贝壳"
    action_button.position = Vector2(22, 475)
    action_button.size = Vector2(170, 54)
    action_button.add_theme_font_size_override("font_size", 19)
    action_button.pressed.connect(_collect_shell)
    add_child(action_button)

    var save_button := Button.new()
    save_button.text = "保存"
    save_button.position = Vector2(1090, 88)
    save_button.size = Vector2(145, 42)
    save_button.pressed.connect(_save_progress)
    add_child(save_button)
    ui_blockers = [top, area_label, panel, dialogue_label, hint_label, talk_button, action_button, save_button, status]

func _panel_style(color: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = radius
    style.corner_radius_top_right = radius
    style.corner_radius_bottom_left = radius
    style.corner_radius_bottom_right = radius
    style.content_margin_left = 14
    style.content_margin_right = 14
    return style

func _is_touch_over_ui(point: Vector2) -> bool:
    for control in ui_blockers:
        if is_instance_valid(control) and control.visible and control.get_global_rect().has_point(point):
            return true
    return false

func _refresh_world() -> void:
    area_label.text = "☀  " + AREA_NAMES[current_area]
    for child in world_layer.get_children():
        child.queue_free()
    var sky := ColorRect.new()
    sky.size = Vector2(WORLD_WIDTH, FLOOR_Y)
    sky.color = AREA_COLORS[current_area]
    world_layer.add_child(sky)
    # sun and distant clouds
    var sun := ColorRect.new()
    sun.position = Vector2(1030, 95)
    sun.size = Vector2(82,82)
    sun.color = Color("#ffe9a8")
    world_layer.add_child(sun)
    for i in range(5):
        var cloud := Polygon2D.new()
        var x := 80.0 + i * 270.0
        cloud.polygon = PackedVector2Array([Vector2(x,145),Vector2(x+35,125),Vector2(x+75,132),Vector2(x+105,116),Vector2(x+145,140),Vector2(x+130,157),Vector2(x+30,160)])
        cloud.color = Color(1,1,1,0.55)
        world_layer.add_child(cloud)
    # distant rolling hills
    var hills := Polygon2D.new()
    hills.polygon = PackedVector2Array([Vector2(0,420),Vector2(150,300),Vector2(330,395),Vector2(530,280),Vector2(760,395),Vector2(1000,285),Vector2(1280,390),Vector2(1280,FLOOR_Y),Vector2(0,FLOOR_Y)])
    hills.color = [Color("#82aa8b"),Color("#71947d"),Color("#719eaa")][current_area]
    world_layer.add_child(hills)
    # layered trees, trunks, foliage
    for i in range(10):
        var x := float(i)*145.0+25
        var trunk := ColorRect.new()
        trunk.position = Vector2(x+28,340)
        trunk.size = Vector2(18,200)
        trunk.color = Color("#795b45")
        world_layer.add_child(trunk)
        var crown := Polygon2D.new()
        crown.polygon = PackedVector2Array([Vector2(x+35,205),Vector2(x-10,330),Vector2(x+5,360),Vector2(x+72,360),Vector2(x+88,320)])
        crown.color = [Color("#4f825e"),Color("#47775b"),Color("#5d9290")][current_area]
        world_layer.add_child(crown)
    var ground := ColorRect.new()
    ground.position = Vector2(0,FLOOR_Y)
    ground.size = Vector2(WORLD_WIDTH,WORLD_HEIGHT-FLOOR_Y)
    ground.color = [Color("#6f9e68"),Color("#64866a"),Color("#c5b18a")][current_area]
    world_layer.add_child(ground)
    # path and flowers
    var path := Polygon2D.new()
    path.polygon = PackedVector2Array([Vector2(0,575),Vector2(1280,575),Vector2(1280,660),Vector2(0,660)])
    path.color = [Color("#a6a078"),Color("#9a9b78"),Color("#dfc89d")][current_area]
    world_layer.add_child(path)
    for i in range(30):
        var flower := Polygon2D.new()
        var x := 20.0 + i*43.0
        flower.polygon = PackedVector2Array([Vector2(x,500),Vector2(x+4,489),Vector2(x+8,500),Vector2(x+4,508)])
        flower.color = Color("#fff0dc") if i%2==0 else Color("#f3a8ba")
        world_layer.add_child(flower)
    # beach details
    if current_area == 2:
        for i in range(6):
            var wave := ColorRect.new()
            wave.position = Vector2(i*220,455+i%2*18)
            wave.size = Vector2(150,5)
            wave.color = Color(1,1,1,0.65)
            world_layer.add_child(wave)
    # shells to collect
    for i in range(4):
        var shell := Polygon2D.new()
        shell.position = Vector2(180+i*270, FLOOR_Y-15)
        shell.polygon = PackedVector2Array([Vector2(-10,0),Vector2(-6,-12),Vector2(0,-17),Vector2(7,-11),Vector2(11,0)])
        shell.color = Color("#f6d7bd")
        world_layer.add_child(shell)

    npc_art = GirlArt.new()
    npc_art.position = NPC_POSITIONS[current_area]
    npc_art.hair_color = Color("#583b4b")
    npc_art.dress_color = Color("#e9a9c4")
    world_layer.add_child(npc_art)
    player_art = GirlArt.new()
    player_art.position = player_position
    player_art.hair_color = Color("#4a3040")
    player_art.dress_color = Color("#83b9e8")
    world_layer.add_child(player_art)
    _update_player_visual()

func _update_player_visual() -> void:
    if is_instance_valid(player_art):
        player_art.position = player_position
        player_art.scale.x = 1.0 if facing_right else -1.0

func _distance_to_npc() -> float:
    return absf(player_position.x-NPC_POSITIONS[current_area].x)

func _update_interaction_ui() -> void:
    if not is_instance_valid(talk_button):
        return
    var nearby := _distance_to_npc() <= INTERACTION_DISTANCE
    talk_button.visible = nearby
    hint_label.text = "靠近莉奈才能交谈" if not nearby else "莉奈正在等你"
    action_button.visible = current_area == 2 or current_area == 0
    var status = get_node_or_null("StatusLabel")
    if status:
        status.text = "♡ %d     贝壳 %d" % [affection, shells]

func _talk_to_npc() -> void:
    if _distance_to_npc() > INTERACTION_DISTANCE:
        dialogue_label.text = "再靠近一点，莉奈才能听见你说话。"
        return
    var lines: Array = DIALOGUE[current_area]
    dialogue_label.text = lines[dialogue_index % lines.size()]
    dialogue_index += 1
    affection += 1
    _update_interaction_ui()
    _save_progress()

func _collect_shell() -> void:
    if current_area != 2 and current_area != 0:
        dialogue_label.text = "这里没有贝壳。去村口或海边看看吧。"
        return
    shells += 1
    dialogue_label.text = "你捡起了一枚漂亮的贝壳。莉奈一定会喜欢。"
    _update_interaction_ui()
    _save_progress()

func _check_area_edge() -> void:
    var side := ""
    if player_position.x >= WORLD_WIDTH-EDGE_MARGIN:
        side = "right"
    elif player_position.x <= EDGE_MARGIN:
        side = "left"
    if side.is_empty():
        return
    var next_area := current_area + (1 if side=="right" else -1)
    if next_area < 0 or next_area >= AREA_NAMES.size():
        player_position.x = WORLD_WIDTH-EDGE_MARGIN if side=="right" else EDGE_MARGIN
        _update_player_visual()
        return
    _transition_to_area(next_area,side)

func _transition_to_area(next_area: int, entered_from: String) -> void:
    transition_lock = true
    current_area = next_area
    dialogue_index = 0
    player_position.x = EDGE_MARGIN+12 if entered_from=="right" else WORLD_WIDTH-EDGE_MARGIN-12
    _refresh_world()
    _update_interaction_ui()
    dialogue_label.text = "你来到了「"+AREA_NAMES[current_area]+"」。新的风景正在眼前展开。"
    var tween := create_tween()
    modulate.a = 0.6
    tween.tween_property(self,"modulate:a",1.0,0.28)
    tween.finished.connect(func(): transition_lock=false)

func _save_progress() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("game","area",current_area)
    cfg.set_value("game","player_x",player_position.x)
    cfg.set_value("game","affection",affection)
    cfg.set_value("game","shells",shells)
    cfg.set_value("game","dialogue_index",dialogue_index)
    cfg.save("user://summer_village_save.cfg")
    dialogue_label.text += "\n（进度已保存）"

func _load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://summer_village_save.cfg") == OK:
        current_area = clampi(int(cfg.get_value("game","area",0)),0,AREA_NAMES.size()-1)
        player_position.x = clampf(float(cfg.get_value("game","player_x",270)),0,WORLD_WIDTH)
        affection = int(cfg.get_value("game","affection",0))
        shells = int(cfg.get_value("game","shells",0))
        dialogue_index = int(cfg.get_value("game","dialogue_index",0))
        _refresh_world()
        _update_interaction_ui()
        dialogue_label.text = "欢迎回来！上次的冒险进度已经恢复。"
