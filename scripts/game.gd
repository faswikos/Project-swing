extends Node3D

var bar: StaticBody3D
var torso: RigidBody3D
var hands: Array[RigidBody3D] = []
var grab_joints: Array[PinJoint3D] = []
var grabbed := false
var regrabs := 0
var hud: Label
var status: Label

func _ready() -> void:
    _make_world()
    _make_gymnast()
    _make_ui()
    _grab(true)

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color("#58a8ef")
    sky_mat.sky_horizon_color = Color("#c4e7ff")
    sky_mat.ground_bottom_color = Color("#d9e7ef")
    sky_mat.ground_horizon_color = Color("#c4e7ff")
    sky.sky_material = sky_mat
    e.sky = sky
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color("#d6e8ff")
    e.ambient_light_energy = 0.9
    env.environment = e
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

    _box("Red Gym Floor", Vector3(0, -0.22, 0), Vector3(22, 0.45, 10), Color("#d84c3e"), true)
    _box("Back Wall", Vector3(0, 3.2, -5.7), Vector3(24, 7, 0.25), Color("#e8e2d4"), false)

    # Uprights and the horizontal gymnastics bar.
    _box("Left Upright", Vector3(-3.15, 2.8, 0), Vector3(0.42, 5.6, 0.55), Color("#d7cdb7"), true)
    _box("Right Upright", Vector3(3.15, 2.8, 0), Vector3(0.42, 5.6, 0.55), Color("#d7cdb7"), true)
    bar = StaticBody3D.new()
    bar.name = "High Bar"
    bar.position = Vector3(0, 4.35, 0)
    var shape := CollisionShape3D.new()
    var cylinder := CylinderShape3D.new()
    cylinder.radius = 0.075
    cylinder.height = 6.3
    shape.shape = cylinder
    shape.rotation_degrees.z = 90
    bar.add_child(shape)
    var rod := MeshInstance3D.new()
    var rod_mesh := CylinderMesh.new()
    rod_mesh.top_radius = 0.075
    rod_mesh.bottom_radius = 0.075
    rod_mesh.height = 6.3
    rod.mesh = rod_mesh
    rod.rotation_degrees.z = 90
    rod.material_override = _mat(Color("#55585b"), 0.35)
    bar.add_child(rod)
    add_child(bar)

    # Soft stylized clouds in the distance.
    for i in range(9):
        var cloud := Node3D.new()
        cloud.position = Vector3(-8.0 + float(i) * 2.0, 6.2 + sin(float(i) * 1.7) * 1.0, -4.7)
        add_child(cloud)
        for j in range(3):
            var puff := MeshInstance3D.new()
            var sphere := SphereMesh.new()
            sphere.radius = 0.55 + (0.18 if j == 1 else 0.0)
            sphere.height = sphere.radius * 1.35
            puff.mesh = sphere
            puff.position = Vector3((float(j) - 1.0) * 0.48, 0.0, 0.0)
            puff.scale = Vector3(1.25, 0.72, 0.6)
            puff.material_override = _mat(Color("#f7fbff"), 0.95)
            cloud.add_child(puff)

    var camera := Camera3D.new()
    camera.position = Vector3(0, 4.1, 13.5)
    camera.fov = 52
    camera.look_at(Vector3(0, 3.0, 0))
    camera.current = true
    add_child(camera)

func _box(n: String, p: Vector3, size: Vector3, color: Color, collision: bool) -> void:
    var mesh := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mesh.mesh = bm
    mesh.material_override = _mat(color)
    mesh.position = p
    add_child(mesh)
    if collision:
        var body := StaticBody3D.new()
        body.position = p
        var cs := CollisionShape3D.new()
        var bs := BoxShape3D.new()
        bs.size = size
        cs.shape = bs
        body.add_child(cs)
        add_child(body)

func _make_gymnast() -> void:
    var dark := Color("#34383a")
    var joint_color := Color("#45494a")
    torso = _capsule("Torso", Vector3(0.0, 3.0, 0), 0.19, 0.82, dark, 2.6)
    var head := _sphere("Head", Vector3(0, 3.63, 0), 0.19, joint_color)
    _joint(torso, head, Vector3(0, 3.48, 0))
    var upper_l := _capsule("UpperArmL", Vector3(-0.25, 3.25, 0), 0.085, 0.56, dark, 0.7)
    var upper_r := _capsule("UpperArmR", Vector3(0.25, 3.25, 0), 0.085, 0.56, dark, 0.7)
    var hand_l := _sphere("HandL", Vector3(-0.48, 3.95, 0), 0.105, joint_color)
    var hand_r := _sphere("HandR", Vector3(0.48, 3.95, 0), 0.105, joint_color)
    hands = [hand_l, hand_r]
    _joint(torso, upper_l, Vector3(-0.16, 3.35, 0))
    _joint(torso, upper_r, Vector3(0.16, 3.35, 0))
    _joint(upper_l, hand_l, Vector3(-0.42, 3.72, 0))
    _joint(upper_r, hand_r, Vector3(0.42, 3.72, 0))
    var leg_l := _capsule("LegL", Vector3(-0.13, 2.35, 0), 0.105, 0.72, dark, 1.0)
    var leg_r := _capsule("LegR", Vector3(0.13, 2.35, 0), 0.105, 0.72, dark, 1.0)
    _joint(torso, leg_l, Vector3(-0.11, 2.65, 0))
    _joint(torso, leg_r, Vector3(0.11, 2.65, 0))

func _capsule(n: String, p: Vector3, r: float, h: float, color: Color, m: float) -> RigidBody3D:
    var b := RigidBody3D.new()
    b.name = n
    b.position = p
    b.mass = m
    b.continuous_cd = true
    var c := CollisionShape3D.new()
    var s := CapsuleShape3D.new()
    s.radius = r
    s.height = h
    c.shape = s
    b.add_child(c)
    var mesh := MeshInstance3D.new()
    var cm := CapsuleMesh.new()
    cm.radius = r
    cm.height = h
    mesh.mesh = cm
    mesh.material_override = _mat(color, 0.65)
    b.add_child(mesh)
    add_child(b)
    return b

func _sphere(n: String, p: Vector3, r: float, color: Color) -> RigidBody3D:
    var b := RigidBody3D.new()
    b.name = n
    b.position = p
    var c := CollisionShape3D.new()
    var s := SphereShape3D.new()
    s.radius = r
    c.shape = s
    b.add_child(c)
    var mesh := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = r
    sm.height = r * 2.0
    mesh.mesh = sm
    mesh.material_override = _mat(color, 0.6)
    b.add_child(mesh)
    add_child(b)
    return b

func _joint(a: RigidBody3D, b: RigidBody3D, p: Vector3) -> void:
    var j := PinJoint3D.new()
    add_child(j)
    j.global_position = p
    j.node_a = j.get_path_to(a)
    j.node_b = j.get_path_to(b)

func _grab(initial := false) -> void:
    if grabbed:
        return
    _clear_grab()
    for i in range(2):
        var j := PinJoint3D.new()
        add_child(j)
        j.global_position = bar.global_position + Vector3(-0.42 if i == 0 else 0.42, 0, 0)
        j.node_a = j.get_path_to(bar)
        j.node_b = j.get_path_to(hands[i])
        grab_joints.append(j)
    grabbed = true
    if not initial:
        regrabs += 1
    status.text = "ПРИЛИПАНИЕ"

func _clear_grab() -> void:
    for j in grab_joints:
        if is_instance_valid(j):
            j.queue_free()
    grab_joints.clear()

func _release() -> void:
    _clear_grab()
    grabbed = false
    status.text = "В ПОЛЁТЕ"

func _impulse(dir: float) -> void:
    torso.apply_torque_impulse(Vector3(0, 0, dir * 2.8))
    torso.apply_central_impulse(Vector3(dir * 0.55, 0.12, 0))

func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    var top := PanelContainer.new()
    top.position = Vector2(18, 12)
    top.add_theme_stylebox_override("panel", _panel_style(Color(0.1, 0.14, 0.18, 0.42), 12))
    layer.add_child(top)
    var top_col := VBoxContainer.new()
    top_col.add_theme_constant_override("separation", 3)
    top.add_child(top_col)
    var title := Label.new()
    title.text = "PROJECT SWING"
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("#d8f5ff"))
    top_col.add_child(title)
    hud = Label.new()
    hud.add_theme_font_size_override("font_size", 17)
    hud.add_theme_color_override("font_color", Color.WHITE)
    top_col.add_child(hud)
    status = Label.new()
    status.add_theme_font_size_override("font_size", 17)
    status.add_theme_color_override("font_color", Color.WHITE)
    top_col.add_child(status)

    _touch_button(layer, "ОТПУСТИТЬ", Vector2(10, 10), Vector2(0, 0.18), Vector2(0.19, 0.40), func(): _release())
    _touch_button(layer, "ПРИЛИПАНИЕ", Vector2(10, 0), Vector2(0, 0.42), Vector2(0.19, 0.78), func(): _grab())
    _touch_button(layer, "СБРОС", Vector2(10, -10), Vector2(0, 0.82), Vector2(0.19, 1.0), func(): get_tree().reload_current_scene())
    _touch_button(layer, "ПРОГИБ", Vector2(-10, 10), Vector2(0.81, 0.02), Vector2(1.0, 0.34), func(): _impulse(1))
    _touch_button(layer, "ГРУППИРОВКА", Vector2(-10, 0), Vector2(0.81, 0.35), Vector2(1.0, 0.67), func(): _impulse(-1))
    _touch_button(layer, "ПРЯМОЕ ТЕЛО", Vector2(-10, -10), Vector2(0.81, 0.68), Vector2(1.0, 1.0), func(): _impulse(0.15))

func _touch_button(layer: CanvasLayer, text_value: String, margin: Vector2, anchor_min: Vector2, anchor_max: Vector2, action: Callable) -> void:
    var b := Button.new()
    b.text = text_value
    b.anchor_left = anchor_min.x
    b.anchor_top = anchor_min.y
    b.anchor_right = anchor_max.x
    b.anchor_bottom = anchor_max.y
    b.offset_left = margin.x
    b.offset_top = margin.y
    b.offset_right = margin.x
    b.offset_bottom = margin.y
    b.add_theme_font_size_override("font_size", 22)
    b.add_theme_color_override("font_color", Color("#202329"))
    b.add_theme_stylebox_override("normal", _panel_style(Color(0.94, 0.94, 0.91, 0.72), 5))
    b.add_theme_stylebox_override("hover", _panel_style(Color(1, 1, 1, 0.86), 5))
    b.add_theme_stylebox_override("pressed", _panel_style(Color("#e1e6e8"), 5))
    b.pressed.connect(action)
    layer.add_child(b)

func _panel_style(color: Color, radius: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.corner_radius_top_left = radius
    s.corner_radius_top_right = radius
    s.corner_radius_bottom_left = radius
    s.corner_radius_bottom_right = radius
    s.content_margin_left = 12
    s.content_margin_right = 12
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s

func _process(_delta: float) -> void:
    if is_instance_valid(hud):
        hud.text = "%d ПЕРЕХВАТА" % regrabs
    if is_instance_valid(status) and grabbed:
        status.text = "ПРИЛИПАНИЕ"

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_left"):
        _impulse(-1)
    elif event.is_action_pressed("ui_right"):
        _impulse(1)
    elif event.is_action_pressed("ui_accept"):
        _grab()
    elif event.is_action_pressed("ui_cancel"):
        get_tree().reload_current_scene()

func _mat(color: Color, roughness: float = 0.75) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m
