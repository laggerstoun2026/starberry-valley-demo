extends Node2D

const WORLD_W := 5200.0
const FLOOR_Y := 430.0
const GRAVITY := 1450.0
const MOVE_SPEED := 300.0
const JUMP_SPEED := -610.0

var player := Vector2(100, 360)
var velocity := Vector2.ZERO
var grounded := false
var facing := 1
var coins := 0
var lives := 3
var state := "menu" # menu, play, pause, win, lose
var camera_x := 0.0
var hurt_timer := 0.0
var invuln := 0.0
var jump_was_down := false
var left_touch := false
var right_touch := false
var jump_touch := false
var time_alive := 0.0

var coin_positions: Array[Vector2] = []
var collected: Array[bool] = []
var enemies: Array[Dictionary] = []
var platforms: Array[Rect2] = []
var springs: Array[Rect2] = []
var checkpoints := [Vector2(1850, 360), Vector2(3550, 360)]
var checkpoint_index := 0

func _ready() -> void:
    _build_level()
    queue_redraw()

func _build_level() -> void:
    platforms = [
        Rect2(360, 350, 130, 22), Rect2(620, 300, 150, 22),
        Rect2(930, 355, 170, 22), Rect2(1240, 315, 150, 22),
        Rect2(1550, 270, 160, 22), Rect2(1940, 350, 160, 22),
        Rect2(2250, 300, 150, 22), Rect2(2540, 345, 190, 22),
        Rect2(2890, 285, 170, 22), Rect2(3220, 330, 160, 22),
        Rect2(3650, 285, 170, 22), Rect2(3970, 340, 150, 22),
        Rect2(4300, 300, 180, 22), Rect2(4660, 345, 170, 22)
    ]
    springs = [Rect2(1110, 408, 34, 22), Rect2(3380, 408, 34, 22)]
    var raw_coins := [
        Vector2(400, 310), Vector2(450, 310), Vector2(670, 255), Vector2(720, 255),
        Vector2(990, 310), Vector2(1040, 310), Vector2(1290, 270), Vector2(1340, 270),
        Vector2(1600, 225), Vector2(1650, 225), Vector2(1780, 375),
        Vector2(1990, 305), Vector2(2040, 305), Vector2(2300, 255), Vector2(2350, 255),
        Vector2(2600, 300), Vector2(2660, 300), Vector2(2940, 240), Vector2(2990, 240),
        Vector2(3270, 285), Vector2(3320, 285), Vector2(3700, 240), Vector2(3750, 240),
        Vector2(4020, 295), Vector2(4070, 295), Vector2(4350, 255), Vector2(4410, 255),
        Vector2(4700, 300), Vector2(4760, 300), Vector2(4900, 375)
    ]
    coin_positions = raw_coins
    collected.resize(coin_positions.size())
    for i in range(collected.size()):
        collected[i] = false
    enemies = [
        {"x": 760.0, "y": 398.0, "min": 700.0, "max": 900.0, "dir": -1.0, "kind": 0, "alive": true},
        {"x": 1450.0, "y": 398.0, "min": 1400.0, "max": 1530.0, "dir": 1.0, "kind": 1, "alive": true},
        {"x": 2150.0, "y": 398.0, "min": 2100.0, "max": 2210.0, "dir": -1.0, "kind": 0, "alive": true},
        {"x": 2780.0, "y": 398.0, "min": 2740.0, "max": 2850.0, "dir": 1.0, "kind": 1, "alive": true},
        {"x": 3890.0, "y": 398.0, "min": 3840.0, "max": 3930.0, "dir": -1.0, "kind": 0, "alive": true},
        {"x": 4500.0, "y": 398.0, "min": 4460.0, "max": 4590.0, "dir": 1.0, "kind": 1, "alive": true}
    ]

func _process(delta: float) -> void:
    time_alive += delta
    if state == "play":
        _update_game(delta)
    queue_redraw()

func _update_game(delta: float) -> void:
    if invuln > 0.0:
        invuln -= delta
    if hurt_timer > 0.0:
        hurt_timer -= delta

    var axis := 0.0
    if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or left_touch:
        axis -= 1.0
    if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or right_touch:
        axis += 1.0
    if axis != 0.0:
        facing = int(sign(axis))
    velocity.x = axis * MOVE_SPEED

    var jump_down := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP) or jump_touch
    if jump_down and not jump_was_down and grounded:
        velocity.y = JUMP_SPEED
        grounded = false
    jump_was_down = jump_down

    velocity.y += GRAVITY * delta
    var old_y := player.y
    player += velocity * delta
    grounded = false

    if player.y >= FLOOR_Y - 36.0:
        player.y = FLOOR_Y - 36.0
        velocity.y = 0.0
        grounded = true

    for p in platforms:
        if player.x + 17 > p.position.x and player.x - 17 < p.end.x:
            if old_y + 36 <= p.position.y + 8 and player.y + 36 >= p.position.y and velocity.y >= 0:
                player.y = p.position.y - 36
                velocity.y = 0
                grounded = true

    for s in springs:
        if Rect2(player - Vector2(15, 30), Vector2(30, 36)).intersects(s) and velocity.y >= 0:
            velocity.y = -800
            grounded = false

    for i in range(coin_positions.size()):
        if not collected[i] and player.distance_to(coin_positions[i]) < 36:
            collected[i] = true
            coins += 1

    for i in range(enemies.size()):
        var e: Dictionary = enemies[i]
        if not e.alive:
            continue
        e.x += e.dir * (90.0 if e.kind == 0 else 125.0) * delta
        if e.x < e.min or e.x > e.max:
            e.dir *= -1.0
        enemies[i] = e
        var enemy_box := Rect2(e.x - 18, e.y - 25, 36, 25)
        var player_box := Rect2(player.x - 14, player.y - 30, 28, 34)
        if player_box.intersects(enemy_box):
            if velocity.y > 120 and player.y < e.y - 10:
                e.alive = false
                enemies[i] = e
                velocity.y = -350
            elif invuln <= 0.0:
                _take_hit()

    if player.y > 620:
        _take_hit()
    camera_x = clamp(player.x - 360, 0.0, WORLD_W - 960.0)
    if player.x > 5050:
        state = "win"

func _take_hit() -> void:
    if invuln > 0.0:
        return
    lives -= 1
    invuln = 1.4
    velocity.y = -350
    player.x = max(80.0, player.x - 100.0)
    if lives <= 0:
        state = "lose"

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        if state == "play":
            state = "pause"
        elif state == "pause":
            state = "play"
    if event is InputEventScreenTouch:
        if event.pressed:
            _touch_down(event.position)
        else:
            left_touch = false
            right_touch = false
            jump_touch = false
    if event is InputEventScreenDrag:
        _touch_down(event.position)
    if event is InputEventMouseButton and event.pressed:
        _touch_down(event.position)
    if event is InputEventMouseButton and not event.pressed:
        left_touch = false
        right_touch = false
        jump_touch = false

func _touch_down(pos: Vector2) -> void:
    if state == "menu":
        if Rect2(350, 300, 260, 90).has_point(pos):
            _start_game()
        return
    if state in ["win", "lose"]:
        if Rect2(350, 320, 260, 85).has_point(pos):
            state = "menu"
        return
    if state == "pause":
        if Rect2(350, 280, 260, 85).has_point(pos):
            state = "play"
        return
    if state == "play":
        if pos.x > 770 and pos.y < 90:
            state = "pause"
            left_touch = false
            right_touch = false
            jump_touch = false
            return
        left_touch = pos.x < 145 and pos.y > 350
        right_touch = pos.x >= 145 and pos.x < 270 and pos.y > 350
        jump_touch = pos.x > 650 and pos.y > 350

func _start_game() -> void:
    player = Vector2(100, 360)
    velocity = Vector2.ZERO
    coins = 0
    lives = 3
    checkpoint_index = 0
    _build_level()
    state = "play"

func _draw() -> void:
    draw_rect(Rect2(0, 0, 960, 540), Color("#8bdcff"))
    _draw_background()
    if state == "menu":
        _draw_menu()
        return
    draw_set_transform(Vector2(-camera_x, 0))
    _draw_world()
    draw_set_transform(Vector2.ZERO)
    _draw_hud()
    _draw_controls()
    if state == "pause":
        _draw_overlay("ПАУЗА", "Продолжить")
    elif state == "win":
        _draw_overlay("УРОВЕНЬ ПРОЙДЕН!", "В меню")
    elif state == "lose":
        _draw_overlay("ПОПРОБУЙ ЕЩЁ!", "В меню")

func _draw_background() -> void:
    # distant clouds
    for i in range(12):
        var x := fposmod(float(i * 173) - camera_x * 0.18, 1150.0) - 80.0
        var y := 55.0 + float((i * 37) % 95)
        draw_circle(Vector2(x, y), 25, Color("#ffffff"))
        draw_circle(Vector2(x + 24, y + 7), 20, Color("#ffffff"))
        draw_circle(Vector2(x - 22, y + 10), 17, Color("#ffffff"))
    # layered hills
    for i in range(10):
        var x := float(i * 180) - fposmod(camera_x * 0.32, 180.0) - 80.0
        draw_colored_polygon(PackedVector2Array([Vector2(x, 430), Vector2(x+95, 235 + (i%3)*28), Vector2(x+210, 430)]), Color("#6bc58b"))
    for i in range(11):
        var x := float(i * 155) - fposmod(camera_x * 0.55, 155.0) - 60.0
        draw_colored_polygon(PackedVector2Array([Vector2(x, 440), Vector2(x+85, 300 + (i%2)*35), Vector2(x+175, 440)]), Color("#42a978"))

func _draw_world() -> void:
    draw_rect(Rect2(0, FLOOR_Y, WORLD_W, 160), Color("#9b633e"))
    draw_rect(Rect2(0, FLOOR_Y, WORLD_W, 18), Color("#55bd58"))
    for x in range(0, int(WORLD_W), 64):
        draw_rect(Rect2(x, FLOOR_Y + 18, 64, 8), Color("#875334"))
        draw_rect(Rect2(x + 8, FLOOR_Y + 48, 10, 8), Color("#b77a4b"))
    for p in platforms:
        draw_rect(Rect2(p.position.x, p.position.y, p.size.x, p.size.y), Color("#a96d42"))
        draw_rect(Rect2(p.position.x, p.position.y, p.size.x, 7), Color("#5bc765"))
        for x in range(int(p.position.x + 12), int(p.end.x - 8), 32):
            draw_rect(Rect2(x, p.position.y + 10, 18, 4), Color("#d18a55"))
    for s in springs:
        draw_rect(s, Color("#f5b52e"))
        draw_line(s.position + Vector2(5, 16), s.position + Vector2(17, 5), Color("#fff1a8"), 4)
        draw_line(s.position + Vector2(17, 5), s.position + Vector2(29, 16), Color("#fff1a8"), 4)
    for i in range(coin_positions.size()):
        if not collected[i]:
            var c := coin_positions[i]
            draw_circle(c, 12, Color("#ffcf3d"))
            draw_circle(c, 8, Color("#fff19a"))
            draw_rect(Rect2(c.x - 2, c.y - 6, 4, 12), Color("#e99b22"))
    for e in enemies:
        if e.alive:
            var ex: float = e.x
            var ey: float = e.y
            if e.kind == 0:
                draw_circle(Vector2(ex, ey - 12), 17, Color("#9c5bd4"))
                draw_circle(Vector2(ex - 6, ey - 15), 3, Color.WHITE)
                draw_circle(Vector2(ex + 6, ey - 15), 3, Color.WHITE)
                draw_circle(Vector2(ex - 5, ey - 15), 1.5, Color("#27213a"))
                draw_circle(Vector2(ex + 7, ey - 15), 1.5, Color("#27213a"))
            else:
                draw_rect(Rect2(ex - 18, ey - 26, 36, 25), Color("#ef7658"), 7)
                draw_circle(Vector2(ex - 7, ey - 17), 3, Color.WHITE)
                draw_circle(Vector2(ex + 7, ey - 17), 3, Color.WHITE)
                draw_line(Vector2(ex - 8, ey - 5), Vector2(ex + 8, ey - 5), Color("#743a36"), 2)
    _draw_player()
    # finish flag
    draw_line(Vector2(5110, 430), Vector2(5110, 270), Color("#6c4a32"), 7)
    draw_colored_polygon(PackedVector2Array([Vector2(5115, 275), Vector2(5200, 300), Vector2(5115, 325)]), Color("#ffdc52"))
    draw_circle(Vector2(5110, 265), 10, Color("#fff1a8"))

func _draw_player() -> void:
    if invuln > 0 and int(time_alive * 12) % 2 == 0:
        return
    var x := player.x
    var y := player.y
    # tiny explorer: teal hood, golden scarf, warm boots
    draw_rect(Rect2(x - 14, y - 25, 28, 29), Color("#267c86"), 7)
    draw_rect(Rect2(x - 12, y - 34, 24, 17), Color("#f1bd62"), 6)
    draw_rect(Rect2(x - 14, y - 38, 28, 10), Color("#1c6574"), 5)
    draw_circle(Vector2(x + facing * 5, y - 27), 2.5, Color("#243344"))
    draw_rect(Rect2(x - 12, y + 2, 10, 8), Color("#704a3b"), 3)
    draw_rect(Rect2(x + 2, y + 2, 10, 8), Color("#704a3b"), 3)
    draw_rect(Rect2(x + facing * 8 - 3, y - 8, 12, 5), Color("#f4d36a"), 2)

func _draw_hud() -> void:
    draw_rect(Rect2(18, 16, 240, 58), Color(0.08, 0.18, 0.2, 0.78), 14)
    draw_string(ThemeDB.fallback_font, Vector2(36, 40), "STAR BERRIES  %02d" % coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#fff3c4"))
    draw_string(ThemeDB.fallback_font, Vector2(36, 62), "HEARTS  " + "♥".repeat(lives), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ff8c91"))
    draw_rect(Rect2(790, 18, 150, 44), Color(0.08, 0.18, 0.2, 0.78), 12)
    draw_string(ThemeDB.fallback_font, Vector2(810, 46), "PAUSE  II", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

func _draw_controls() -> void:
    _button(Vector2(70, 460), "◀")
    _button(Vector2(190, 460), "▶")
    _button(Vector2(850, 460), "A")

func _button(pos: Vector2, label: String) -> void:
    draw_circle(pos, 42, Color(0.08, 0.18, 0.2, 0.48))
    draw_circle(pos, 35, Color(0.45, 0.85, 0.76, 0.75))
    draw_string(ThemeDB.fallback_font, pos + Vector2(-13, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("#143d45"))

func _draw_menu() -> void:
    draw_rect(Rect2(0, 0, 960, 540), Color(0.05, 0.14, 0.2, 0.24))
    draw_string(ThemeDB.fallback_font, Vector2(245, 160), "STARBERRY VALLEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color("#fff4c4"))
    draw_string(ThemeDB.fallback_font, Vector2(335, 215), "A tiny adventure begins...", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ffffff"))
    draw_rect(Rect2(350, 300, 260, 90), Color("#f3b93f"), 22)
    draw_rect(Rect2(358, 308, 244, 74), Color("#ffe17a"), 18)
    draw_string(ThemeDB.fallback_font, Vector2(425, 355), "PLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#68452b"))
    draw_string(ThemeDB.fallback_font, Vector2(305, 455), "Move: ◀ ▶     Jump: A     Collect star berries!", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#ffffff"))

func _draw_overlay(title: String, button_text: String) -> void:
    draw_rect(Rect2(0, 0, 960, 540), Color(0.02, 0.08, 0.12, 0.72))
    draw_rect(Rect2(220, 150, 520, 270), Color("#fff0bd"), 24)
    draw_string(ThemeDB.fallback_font, Vector2(300, 235), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("#31545a"))
    draw_string(ThemeDB.fallback_font, Vector2(355, 280), "Collected: %d star berries" % coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#5a6d61"))
    draw_rect(Rect2(350, 320, 260, 85), Color("#f3b93f"), 18)
    draw_string(ThemeDB.fallback_font, Vector2(410, 372), button_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("#68452b"))
