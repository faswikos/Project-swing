extends Node3D

var bars: Array[StaticBody3D] = []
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
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color("#101722")
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color("#b9c9e8")
    e.ambient_light_energy = 0.8
    env.environment = e
    add_child(env)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-45, -25, 0)
    add_child(light)
    var floor := StaticBody3D.new()
    floor.position.y = -0.3
    var fc := CollisionShape3D.new()
    var fs := BoxShape3D.new()
    fs.size = Vector3(22, 0.6, 8)
    fc.shape = fs
    floor.add_child(fc)
    var fm := MeshInstance3D.new()
    var fmesh := BoxMesh.new()
    fmesh.size = fs.size
    fm.mesh = fmesh
    fm.material_override = _mat(Color("#252f40"))
    floor.add_child(fm)
    add_child(floor)
    for i in range(3):
        var x := -3.2 + float(i) * 3.2
        var y := 4.1 + (0.55 if i == 1 else 0.0)
        var bar := StaticBody3D.new()
        bar.position = Vector3(x, y, 0)
        var cs := CollisionShape3D.new()
        var sh := CylinderShape3D.new()
        sh.radius = 0.07
        sh.height = 2.8
        cs.shape = sh
        cs.rotation_degrees.z = 90
        bar.add_child(cs)
        var mesh := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 0.07
        cm.bottom_radius = 0.07
        cm.height = 2.8
        mesh.mesh = cm
        mesh.rotation_degrees.z = 90
        mesh.material_override = _mat(Color("#55d6e8"))
        bar.add_child(mesh)
        add_child(bar)
        bars.append(bar)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 4, 13)
    camera.look_at(Vector3(0, 2.3, 0))
    camera.current = true
    add_child(camera)

func _make_gymnast() -> void:
    torso = _capsule("Torso", Vector3(0, 2.65, 0), 0.25, 0.9, Color("#f3a45f"), 3.0)
    var head := _sphere("Head", Vector3(0, 3.35, 0), 0.2, Color("#f4d0ad"))
    _joint(torso, head, Vector3(0, 3.18, 0))
    var al := _capsule("ArmL", Vector3(-0.3, 2.95, 0), 0.1, 0.62, Color("#f3a45f"), 0.8)
    var ar := _capsule("ArmR", Vector3(0.3, 2.95, 0), 0.1, 0.62, Color("#f3a45f"), 0.8)
    var hl := _sphere("HandL", Vector3(-0.45, 3.25, 0), 0.12, Color("#f4d0ad"))
    var hr := _sphere("HandR", Vector3(0.45, 3.25, 0), 0.12, Color("#f4d0ad"))
    hands = [hl, hr]
    _joint(torso, al, Vector3(-0.18, 3.0, 0))
    _joint(torso, ar, Vector3(0.18, 3.0, 0))
    _joint(al, hl, Vector3(-0.42, 3.2, 0))
    _joint(ar, hr, Vector3(0.42, 3.2, 0))
    var ll := _capsule("LegL", Vector3(-0.13, 2.0, 0), 0.13, 0.75, Color("#64a9ed"), 1.0)
    var lr := _capsule("LegR", Vector3(0.13, 2.0, 0), 0.13, 0.75, Color("#64a9ed"), 1.0)
    _joint(torso, ll, Vector3(-0.12, 2.25, 0))
    _joint(torso, lr, Vector3(0.12, 2.25, 0))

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
    mesh.material_override = _mat(color)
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
    mesh.material_override = _mat(color)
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
    var mid := (hands[0].global_position + hands[1].global_position) * 0.5
    var nearest: StaticBody3D
    var distance := 999.0
    for bar in bars:
        var d := mid.distance_to(bar.global_position)
        if d < distance:
            distance = d
            nearest = bar
    if nearest == null or (not initial and distance > 2.8):
        status.text = "NO BAR IN REACH"
        return
    _clear_grab()
    for i in range(2):
        var j := PinJoint3D.new()
        add_child(j)
        j.global_position = nearest.global_position + Vector3(-0.42 if i == 0 else 0.42, 0, 0)
        j.node_a = j.get_path_to(nearest)
        j.node_b = j.get_path_to(hands[i])
        grab_joints.append(j)
    grabbed = true
    if not initial:
        regrabs += 1
    status.text = "HOLDING"

func _clear_grab() -> void:
    for j in grab_joints:
        if is_instance_valid(j):
            j.queue_free()
    grab_joints.clear()

func _release() -> void:
    _clear_grab()
    grabbed = false
    status.text = "RELEASED"

func _impulse(dir: float) -> void:
    torso.apply_torque_impulse(Vector3(0, 0, dir * 2.5))
    torso.apply_central_impulse(Vector3(dir * 0.65, 0.15, 0))

func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(22, 20)
    layer.add_child(panel)
    var col := VBoxContainer.new()
    panel.add_child(col)
    var title := Label.new()
    title.text = "PROJECT SWING"
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("#55d6e8"))
    col.add_child(title)
    hud = Label.new()
    col.add_child(hud)
    status = Label.new()
    col.add_child(status)
    var row := HBoxContainer.new()
    row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    row.position = Vector2(-500, -90)
    layer.add_child(row)
    _button(row, "TUCK", func(): _impulse(-1))
    _button(row, "RELEASE", func(): _release())
    _button(row, "REGRAB", func(): _grab())
    _button(row, "ARCH", func(): _impulse(1))
    _button(row, "RESET", func(): get_tree().reload_current_scene())

func _button(parent: Control, label_text: String, action: Callable) -> void:
    var b := Button.new()
    b.text = label_text
    b.custom_minimum_size = Vector2(92, 56)
    b.pressed.connect(action)
    parent.add_child(b)

func _process(_delta: float) -> void:
    if is_instance_valid(hud):
        hud.text = "REGRABS  %d\n%s" % [regrabs, "HANDS LOCKED" if grabbed else "IN AIR"]

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_left"):
        _impulse(-1)
    elif event.is_action_pressed("ui_right"):
        _impulse(1)
    elif event.is_action_pressed("ui_accept"):
        _grab()
    elif event.is_action_pressed("ui_cancel"):
        get_tree().reload_current_scene()

func _mat(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.75
    return m
