extends CharacterBody3D

@onready var camera: Camera3D = $Camera3D
@onready var touch_controls: Node2D = $"../TouchControls"

var low_view := false

func toggle_low_view() -> void:
    low_view = not low_view

func _ready() -> void:
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if OS.has_feature("mobile"):
        return
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        apply_look(event.relative, 0.0025)

func apply_look(relative: Vector2, sensitivity: float) -> void:
    rotate_y(-relative.x * sensitivity)
    camera.rotation.x = clampf(camera.rotation.x - relative.y * sensitivity, -1.4, 1.4)

func _physics_process(delta: float) -> void:
    camera.position.y = move_toward(camera.position.y, -0.25 if low_view else 0.68, 3.6 * delta)
    var movement := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    movement += Vector2(
        float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
        float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
    )
    movement += touch_controls.movement as Vector2
    var direction := transform.basis * Vector3(movement.x, 0, movement.y).limit_length()
    velocity.x = direction.x * (1.85 if low_view else 3.15)
    velocity.z = direction.z * (1.85 if low_view else 3.15)
    velocity.y -= 14.0 * delta
    move_and_slide()
