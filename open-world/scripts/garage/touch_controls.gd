extends Node2D

const RADIUS := 69.0
const DEAD_ZONE := 0.12

@onready var player: CharacterBody3D = $"../Player"

var movement := Vector2.ZERO
var move_finger := -1
var look_finger := -1
var center := Vector2.ZERO
var handle := Vector2.ZERO
var touch_mode := false

func _ready() -> void:
    touch_mode = OS.has_feature("mobile") or "--touch-preview" in OS.get_cmdline_user_args()
    visible = touch_mode
    if touch_mode:
        $"../Controls".hide()
    get_viewport().size_changed.connect(_reset_center)
    _reset_center()

func _reset_center() -> void:
    var size := get_viewport_rect().size
    center = Vector2(126.0, size.y - 126.0)
    handle = center
    movement = Vector2.ZERO
    move_finger = -1
    look_finger = -1
    queue_redraw()

func _low_view_button() -> Rect2:
    return Rect2(get_viewport_rect().size - Vector2(190, 100), Vector2(162, 64))

func _input(event: InputEvent) -> void:
    if not touch_mode:
        return
    if event is InputEventScreenTouch:
        if event.pressed and not event.canceled:
            var session := get_parent()
            if session.has_method("is_board_button_at") and session.is_board_button_at(event.position):
                return
            if _low_view_button().has_point(event.position):
                player.toggle_low_view()
                queue_redraw()
                get_viewport().set_input_as_handled()
                return
            if event.position.x < get_viewport_rect().size.x * 0.46 and move_finger == -1:
                move_finger = event.index
                center = event.position.clamp(Vector2(80, 80), get_viewport_rect().size - Vector2(80, 80))
                _move_stick(event.position)
                get_viewport().set_input_as_handled()
            elif event.position.x >= get_viewport_rect().size.x * 0.46 and look_finger == -1:
                look_finger = event.index
                get_viewport().set_input_as_handled()
        elif move_finger == event.index:
            move_finger = -1
            center = Vector2(126, get_viewport_rect().size.y - 126)
            handle = center
            movement = Vector2.ZERO
            queue_redraw()
            get_viewport().set_input_as_handled()
        elif look_finger == event.index:
            look_finger = -1
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        if event.index == move_finger:
            _move_stick(event.position)
            get_viewport().set_input_as_handled()
        elif event.index == look_finger:
            player.apply_look(event.relative, 0.005)
            get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
        _reset_center()

func _move_stick(touch_position: Vector2) -> void:
    var offset := (touch_position - center).limit_length(RADIUS)
    handle = center + offset
    var strength := clampf((offset.length() / RADIUS - DEAD_ZONE) / (1.0 - DEAD_ZONE), 0.0, 1.0)
    movement = offset.normalized() * strength
    queue_redraw()

func _draw() -> void:
    if not touch_mode:
        return
    draw_circle(center, RADIUS, Color(0.04, 0.07, 0.1, 0.39), true, -1.0, true)
    draw_arc(center, RADIUS, 0.0, TAU, 64, Color(0.84, 0.9, 1.0, 0.48), 2.0, true)
    draw_circle(handle, 26.0, Color(0.85, 0.91, 1.0, 0.42), true, -1.0, true)
    var font := ThemeDB.fallback_font
    draw_string(font, Vector2(23, 38), "LEFT THUMB  MOVE     •     RIGHT THUMB  LOOK", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1.0, 1.0, 1.0, 0.86))

    var button := _low_view_button()
    draw_rect(button, Color(0.06, 0.11, 0.16, 0.77))
    draw_rect(button, Color(0.8, 0.9, 1, 0.6), false, 2.0)
    var caption := "STAND UP" if player.low_view else "LOW VIEW"
    draw_string(font, button.position + Vector2(0, 39), caption, HORIZONTAL_ALIGNMENT_CENTER, button.size.x, 22, Color.WHITE)
