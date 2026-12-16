extends Control

const WORLD_WIDTH := 1280.0
const WORLD_HEIGHT := 720.0
const FLOOR_Y := 535.0
const PLAYER_SPEED := 310.0
const INTERACTION_DISTANCE := 150.0
const EDGE_MARGIN := 28.0
const SHELL_POSITIONS := [[Vector2(390, FLOOR_Y-12), Vector2(720, FLOOR_Y-12)], [], [Vector2(250, FLOOR_Y-12), Vector2(560, FLOOR_Y-12), Vector2(1050, FLOOR_Y-12)]]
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
var player_art: AnimatedSprite2D
var npc_art: AnimatedSprite2D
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
var collected_shells: Array[String] = []
var quest_label: Label
var date_button: Button
var is_evening := false
var date_choice_pending := false
var relationship_status := "朋友"
var choice_love_button: Button
var choice_wait_button: Button
var portrait_rect: TextureRect
var ui_blockers: Array[Control] = []
var ambient_time := 0.0
var ambient_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var player_outfit := 0
var outfit_button: Button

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
        draw_circle(Vector2(0, -3), 8, Color(0.12, 0.19, 0.16, 0.22))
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
    _setup_audio()
    _refresh_world()
    _update_interaction_ui()
    _load_progress()

func _setup_audio() -> void:
    ambient_player = AudioStreamPlayer.new()
    ambient_player.name = "CoastalAmbience"
    var ambience := load("res://art/audio/coastal_ambience.wav") as AudioStreamWAV
    if ambience:
        ambience.loop_mode = AudioStreamWAV.LOOP_FORWARD
        ambient_player.stream = ambience
        ambient_player.volume_db = -20.0
        add_child(ambient_player)
        ambient_player.play()
    sfx_player = AudioStreamPlayer.new()
    sfx_player.name = "InteractionSFX"
    sfx_player.volume_db = -7.0
    add_child(sfx_player)

func _play_sfx(path: String) -> void:
    if is_instance_valid(sfx_player):
        sfx_player.stream = load(path)
        sfx_player.play()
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
        var next_animation := "walk" if not is_zero_approx(direction) else "idle"
        if player_art.animation != next_animation:
            player_art.play(next_animation)
    _check_area_edge()
    _update_interaction_ui()

func _build_ui() -> void:
    world_layer = Control.new()
    world_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(world_layer)

    portrait_rect = TextureRect.new()
    portrait_rect.name = "RinaDialoguePortrait"
    portrait_rect.texture = load("res://art/characters/rina_portrait.svg")
    portrait_rect.position = Vector2(1000, 220)
    portrait_rect.size = Vector2(245, 320)
    portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    portrait_rect.visible = false
    add_child(portrait_rect)
    var top := Panel.new()
    top.position = Vector2(22, 16)
    top.size = Vector2(1236, 62)
    top.add_theme_stylebox_override("panel", _panel_style(Color(0.08,0.16,0.2,0.78), 18))
    add_child(top)
    area_label = Label.new()
    area_label.position = Vector2(44, 23)
    area_label.size = Vector2(430, 48)
    area_label.add_theme_font_size_override("font_size", 29)
    area_label.add_theme_color_override("font_color", Color.WHITE)
    add_child(area_label)
    quest_label = Label.new()
    quest_label.position = Vector2(470, 29)
    quest_label.size = Vector2(390, 38)
    quest_label.add_theme_font_size_override("font_size", 18)
    quest_label.add_theme_color_override("font_color", Color("#fff2d8"))
    quest_label.text = "任务：收集海边贝壳（0/3）"
    add_child(quest_label)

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

    date_button = Button.new()
    date_button.text = "和莉奈看日落"
    date_button.position = Vector2(1010, 475)
    date_button.size = Vector2(225, 54)
    date_button.add_theme_font_size_override("font_size", 18)
    date_button.pressed.connect(_start_evening_date)
    add_child(date_button)

    choice_love_button = Button.new()
    choice_love_button.text = "我也喜欢你"
    choice_love_button.position = Vector2(890, 598)
    choice_love_button.size = Vector2(160, 60)
    choice_love_button.add_theme_font_size_override("font_size", 19)
    choice_love_button.pressed.connect(_choose_love)
    add_child(choice_love_button)
    choice_wait_button = Button.new()
    choice_wait_button.text = "让我再想想"
    choice_wait_button.position = Vector2(1055, 598)
    choice_wait_button.size = Vector2(175, 60)
    choice_wait_button.add_theme_font_size_override("font_size", 19)
    choice_wait_button.pressed.connect(_choose_wait)
    add_child(choice_wait_button)

    outfit_button = Button.new()
    outfit_button.text = "更换服装"
    outfit_button.position = Vector2(205, 475)
    outfit_button.size = Vector2(170, 54)
    outfit_button.add_theme_font_size_override("font_size", 19)
    outfit_button.pressed.connect(_cycle_outfit)
    add_child(outfit_button)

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
    ui_blockers = [top, area_label, panel, dialogue_label, hint_label, talk_button, action_button, date_button, choice_love_button, choice_wait_button, outfit_button, save_button, status]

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

func _make_character_sprite(x: float, atlas_row: int, outfit_index: int = 0) -> AnimatedSprite2D:
    var is_player := atlas_row == 0
    var atlas_texture: Texture2D = load("res://art/characters/male_outfits.svg") if is_player else load("res://art/characters/girls_sheet.svg")
    var sprite_frames := SpriteFrames.new()
    sprite_frames.add_animation("idle")
    sprite_frames.set_animation_speed("idle", 4.0)
    sprite_frames.add_animation("walk")
    sprite_frames.set_animation_speed("walk", 8.0)
    sprite_frames.set_animation_loop("walk", true)
    for frame_index in range(4):
        var frame := AtlasTexture.new()
        frame.atlas = atlas_texture
        var atlas_column := outfit_index if is_player else frame_index
        frame.region = Rect2(atlas_column * 256, 0 if is_player else atlas_row * 512, 256, 512)
        sprite_frames.add_frame("walk", frame)
        if frame_index == 0:
            sprite_frames.add_frame("idle", frame)
    var sprite := AnimatedSprite2D.new()
    sprite.sprite_frames = sprite_frames
    sprite.animation = "idle"
    sprite.position = Vector2(x, FLOOR_Y - 256.0 * 0.52)
    sprite.scale = Vector2(0.52, 0.52)
    sprite.play("idle")
    world_layer.add_child(sprite)
    return sprite

func _refresh_world() -> void:
    area_label.text = "☀  " + AREA_NAMES[current_area]
    for child in world_layer.get_children():
        child.queue_free()
    var background_paths := [
        "res://art/backgrounds/village.svg",
        "res://art/backgrounds/forest.svg",
        "res://art/backgrounds/beach.svg"
    ]
    var background := TextureRect.new()
    background.texture = load(background_paths[current_area])
    background.position = Vector2.ZERO
    background.size = Vector2(WORLD_WIDTH, WORLD_HEIGHT)
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_SCALE
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    world_layer.add_child(background)

    var rng := RandomNumberGenerator.new()
    rng.seed = 8200 + current_area
    for i in range(54):
        var x := rng.randf_range(12.0, WORLD_WIDTH - 12.0)
        var y := rng.randf_range(500.0, 548.0)
        var tuft := Line2D.new()
        tuft.width = 2.0
        tuft.default_color = [Color("#477c50"), Color("#3e694b"), Color("#a78b55")][current_area]
        tuft.add_point(Vector2(x, y))
        tuft.add_point(Vector2(x - 4, y - rng.randf_range(5.0, 11.0)))
        tuft.add_point(Vector2(x + 2, y - rng.randf_range(7.0, 14.0)))
        world_layer.add_child(tuft)

    for shell_index in range(SHELL_POSITIONS[current_area].size()):
        var shell_id := "%d_%d" % [current_area, shell_index]
        if collected_shells.has(shell_id):
            continue
        var shell := Polygon2D.new()
        shell.name = "Shell_" + shell_id
        shell.position = SHELL_POSITIONS[current_area][shell_index]
        shell.polygon = PackedVector2Array([Vector2(-10,0),Vector2(-8,-10),Vector2(-2,-17),Vector2(5,-13),Vector2(11,0)])
        shell.color = Color("#f6d7bd")
        world_layer.add_child(shell)

    npc_art = _make_character_sprite(NPC_POSITIONS[current_area].x, 1)
    player_art = _make_character_sprite(player_position.x, 0, player_outfit)
    _update_player_visual()
    if is_evening:
        var evening := ColorRect.new()
        evening.name = "EveningColorGrade"
        evening.color = Color(0.10, 0.16, 0.32, 0.38)
        evening.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        evening.mouse_filter = Control.MOUSE_FILTER_IGNORE
        world_layer.add_child(evening)
func _cycle_outfit() -> void:
    player_outfit = (player_outfit + 1) % 4
    if is_instance_valid(player_art):
        player_art.queue_free()
    player_art = _make_character_sprite(player_position.x, 0, player_outfit)
    _update_player_visual()
    var outfit_names := ["白衬衫·长裤", "浅蓝衬衫·短裤", "深色连帽外套", "海岛花衬衫"]
    dialogue_label.text = "已换上：" + outfit_names[player_outfit]
    _save_progress()

func _update_player_visual() -> void:
    if is_instance_valid(player_art):
        player_art.position = Vector2(player_position.x, FLOOR_Y - 256.0 * 0.52)
        player_art.scale.x = 1.0 if facing_right else -1.0

func _distance_to_npc() -> float:
    return absf(player_position.x-NPC_POSITIONS[current_area].x)

func _update_interaction_ui() -> void:
    if not is_instance_valid(talk_button):
        return
    var nearby := _distance_to_npc() <= INTERACTION_DISTANCE
    portrait_rect.visible = _distance_to_npc() <= INTERACTION_DISTANCE + 70.0
    talk_button.visible = nearby and not date_choice_pending
    choice_love_button.visible = date_choice_pending
    choice_wait_button.visible = date_choice_pending
    hint_label.text = "靠近莉奈才能交谈" if not nearby else "莉奈正在等你"
    action_button.visible = _nearest_shell_id() != ""
    date_button.visible = current_area == 2 and quest_step >= 2 and _distance_to_npc() <= INTERACTION_DISTANCE and not date_choice_pending and not is_evening
    if quest_step == 0:
        quest_label.text = "任务：收集海边贝壳（%d/3）" % mini(shells, 3)
    elif quest_step == 1:
        quest_label.text = "任务：把贝壳交给莉奈"
    else:
        quest_label.text = "任务完成：海风与约定  ✓"
    var status = get_node_or_null("StatusLabel")
    if status:
        status.text = "♡ %d  %s  贝壳 %d" % [affection, relationship_status, shells]

func _talk_to_npc() -> void:
    _play_sfx("res://art/audio/ui_tap.wav")
    if _distance_to_npc() > INTERACTION_DISTANCE:
        dialogue_label.text = "再靠近一点，莉奈才能听见你说话。"
        return
    portrait_rect.texture = load("res://art/characters/rina_portrait_happy.svg")
    if quest_step == 1:
        dialogue_label.text = "莉奈：这些贝壳……是你特意为我收集的吗？我会好好珍藏。\n莉奈：那么，今天傍晚可以陪我去海边吗？"
        quest_step = 2
        affection += 5
        _update_interaction_ui()
        _save_progress()
        return
    if quest_step == 2 and affection >= 8:
        dialogue_label.text = "莉奈：和你一起看过的风景，我都记得。下次也要一起出来玩哦。"
        affection += 1
        _update_interaction_ui()
        _save_progress()
        return
    var lines: Array = DIALOGUE[current_area]
    dialogue_label.text = lines[dialogue_index % lines.size()]
    dialogue_index += 1
    affection += 1
    _update_interaction_ui()
    _save_progress()

func _start_evening_date() -> void:
    if current_area != 2 or quest_step < 2 or _distance_to_npc() > INTERACTION_DISTANCE:
        dialogue_label.text = "先完成和莉奈的约定，再一起去看日落吧。"
        return
    is_evening = true
    date_choice_pending = true
    portrait_rect.texture = load("res://art/characters/rina_portrait_shy.svg")
    affection += 3
    _refresh_world()
    _update_interaction_ui()
    dialogue_label.text = "莉奈：海风变凉了呢……谢谢你今天陪我走过这么多地方。" + "\n\n" + "她轻轻握住你的手。两人并肩坐在栈道边，看着夕阳慢慢沉入海面。" + "\n\n" + "莉奈：我今年22岁，已经认真想过自己的心意。我喜欢和你在一起。今天的约定，可以变成以后每一个夏天吗？"
    _save_progress()
func _choose_love() -> void:
    date_choice_pending = false
    relationship_status = "恋人"
    affection += 5
    dialogue_label.text = "你：我也喜欢你。" + "\n\n" + "莉奈露出安心的笑容，轻轻握住你的手。你们在晚霞下相拥，交换了一个温柔的吻。"
    _update_interaction_ui()
    _save_progress()

func _choose_wait() -> void:
    date_choice_pending = false
    relationship_status = "慢慢靠近"
    affection += 1
    dialogue_label.text = "你：我很珍惜现在的关系，想再多了解彼此一点。" + "\n\n" + "莉奈：好呀。我们不用着急，我愿意和你一起慢慢走下去。"
    _update_interaction_ui()
    _save_progress()
func _nearest_shell_id() -> String:
    var best_id := ""
    var best_distance := 80.0
    for shell_index in range(SHELL_POSITIONS[current_area].size()):
        var shell_id := "%d_%d" % [current_area, shell_index]
        if collected_shells.has(shell_id):
            continue
        var distance := absf(player_position.x - SHELL_POSITIONS[current_area][shell_index].x)
        if distance < best_distance:
            best_distance = distance
            best_id = shell_id
    return best_id

func _collect_shell() -> void:
    var shell_id := _nearest_shell_id()
    if shell_id.is_empty():
        dialogue_label.text = "再靠近一点，才能拾起地上的贝壳。"
        return
    collected_shells.append(shell_id)
    _play_sfx("res://art/audio/shell_pickup.wav")
    shells += 1
    var shell_node := world_layer.get_node_or_null("Shell_" + shell_id)
    if shell_node:
        shell_node.queue_free()
    if quest_step == 0 and shells >= 3:
        quest_step = 1
        dialogue_label.text = "你收集到了足够的贝壳。去找莉奈，把它们送给她吧！"
    else:
        dialogue_label.text = "你捡起了一枚漂亮的贝壳。\n（收集进度：%d/3）" % mini(shells, 3)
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
    _play_sfx("res://art/audio/ui_tap.wav")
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
    cfg.set_value("game","player_outfit",player_outfit)\n    cfg.set_value("game","area",current_area)
    cfg.set_value("game","player_x",player_position.x)
    cfg.set_value("game","affection",affection)
    cfg.set_value("game","shells",shells)
    cfg.set_value("game","dialogue_index",dialogue_index)
    cfg.set_value("game","quest_step",quest_step)
    cfg.set_value("game","is_evening",is_evening)
    cfg.set_value("game","relationship_status",relationship_status)
    cfg.set_value("game","collected_shells",collected_shells)
    cfg.save("user://summer_village_save.cfg")
    dialogue_label.text += "\n（进度已保存）"

func _load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://summer_village_save.cfg") == OK:
        player_outfit = clampi(int(cfg.get_value("game","player_outfit",0)),0,3)\n        current_area = clampi(int(cfg.get_value("game","area",0)),0,AREA_NAMES.size()-1)
        player_position.x = clampf(float(cfg.get_value("game","player_x",270)),0,WORLD_WIDTH)
        affection = int(cfg.get_value("game","affection",0))
        shells = int(cfg.get_value("game","shells",0))
        dialogue_index = int(cfg.get_value("game","dialogue_index",0))
        quest_step = int(cfg.get_value("game","quest_step",0))
        is_evening = bool(cfg.get_value("game","is_evening",false))
        relationship_status = str(cfg.get_value("game","relationship_status","朋友"))
        collected_shells.clear()
        for shell_id in cfg.get_value("game","collected_shells",[]):
            collected_shells.append(str(shell_id))
        _refresh_world()
        _update_interaction_ui()
        dialogue_label.text = "欢迎回来！上次的冒险进度已经恢复。"
