extends Node2D

const ROPE_LENGTH := 175.0
const GRAVITY := 850.0
const WORLD_STEP := 420.0
var anchor := Vector2(260, 210)
var player := Vector2.ZERO
var velocity := Vector2.ZERO
var angle := -0.72
var angular_speed := 0.0
var attached := true
var score := 0
var camera_x := 0.0
var game_over := false
var hud: Label
var action_button: Button

func _ready() -> void:
    player = anchor + Vector2(sin(angle), cos(angle)) * ROPE_LENGTH
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(24, 18)
    hud.add_theme_font_size_override("font_size", 28)
    hud.add_theme_color_override("font_color", Color("#172b42"))
    layer.add_child(hud)
    action_button = Button.new()
    action_button.text = "ОТПУСТИТЬ"
    action_button.anchor_left = 0.72
    action_button.anchor_top = 0.82
    action_button.anchor_right = 0.98
    action_button.anchor_bottom = 0.97
    action_button.add_theme_font_size_override("font_size", 26)
    action_button.pressed.connect(_action)
    layer.add_child(action_button)
    _update_hud()

func _physics_process(delta: float) -> void:
    if game_over:
        return
    if attached:
        angular_speed += -(GRAVITY / ROPE_LENGTH) * sin(angle) * delta
        angle += angular_speed * delta
        player = anchor + Vector2(sin(angle), cos(angle)) * ROPE_LENGTH
        if abs(angle) > 1.15:
            score += 1
            _update_hud()
    else:
        velocity.y += GRAVITY * delta
        player += velocity * delta
        var next_anchor := Vector2(anchor.x + WORLD_STEP, anchor.y)
        if player.distance_to(next_anchor) < 52.0 and velocity.x > 0.0:
            anchor = next_anchor
            angle = -0.72
            angular_speed = 0.0
            attached = true
            action_button.text = "ОТПУСТИТЬ"
            score += 10
            _update_hud()
        elif player.y > 690.0:
            game_over = true
            action_button.text = "ЗАНОВО"
    camera_x = max(0.0, player.x - 430.0)
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#78bdf5"))
    for i in range(12):
        var cx := float(i) * 260.0 - fposmod(camera_x * 0.25, 260.0)
        draw_circle(Vector2(cx + 70, 95), 27, Color("#ffffff", 0.8))
        draw_circle(Vector2(cx + 105, 88), 35, Color("#ffffff", 0.8))
        draw_circle(Vector2(cx + 140, 98), 24, Color("#ffffff", 0.8))
    draw_rect(Rect2(0, 575, 1280, 145), Color("#e85b4c"))
    for i in range(8):
        var ax := 260.0 + float(i) * WORLD_STEP - camera_x
        draw_rect(Rect2(ax - 8, 145, 16, 430), Color("#d9cfba"))
        draw_line(Vector2(ax, 210), Vector2(ax + 145, 210), Color("#50545a"), 9)
    var sa := anchor - Vector2(camera_x, 0)
    var sp := player - Vector2(camera_x, 0)
    if attached:
        draw_line(sa, sp, Color("#4b4d50"), 5)
    draw_circle(sp + Vector2(0, 18), 19, Color("#34383a"))
    draw_line(sp + Vector2(-4, 28), sp + Vector2(-13, 65), Color("#34383a"), 13)
    draw_line(sp + Vector2(4, 28), sp + Vector2(15, 65), Color("#34383a"), 13)
    draw_line(sp + Vector2(-5, 0), sp + Vector2(-24, -23), Color("#34383a"), 10)
    draw_line(sp + Vector2(5, 0), sp + Vector2(24, -23), Color("#34383a"), 10)
    draw_circle(sp, 14, Color("#34383a"))
    if game_over:
        draw_string(ThemeDB.fallback_font, Vector2(450, 330), "ПОПРОБУЙ ЕЩЁ РАЗ", HORIZONTAL_ALIGNMENT_CENTER, 380, 30, Color.WHITE)

func _action() -> void:
    if game_over:
        get_tree().reload_current_scene()
    elif attached:
        attached = false
        velocity = Vector2(cos(angle), -sin(angle)) * (angular_speed * ROPE_LENGTH)
        velocity.x = max(velocity.x, 260.0)
        action_button.text = "ЖДИ ПЕРЕХВАТ"
    else:
        velocity.x += 75.0

func _update_hud() -> void:
    if is_instance_valid(hud):
        hud.text = "PROJECT SWING   •   ОЧКИ: %d" % score
