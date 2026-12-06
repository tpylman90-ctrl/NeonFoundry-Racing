extends CanvasLayer
## Lightweight veil, kept alive between visits. No work starts until a frame can paint it.
const NIGHT := Color("#111d26")
var title: Label
var rail: ProgressBar

func _ready() -> void:
    layer=15
    var cover := ColorRect.new()
    cover.color=NIGHT
    add_child(cover)
    cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center := CenterContainer.new()
    cover.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var stack := VBoxContainer.new()
    stack.custom_minimum_size=Vector2(367,0)
    stack.add_theme_constant_override("separation",12)
    center.add_child(stack)
    var eyebrow := Label.new()
    eyebrow.text="FOUNDRY CITY   /   WALK-IN MARKET"
    eyebrow.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    eyebrow.add_theme_font_size_override("font_size",15)
    eyebrow.modulate=Color("#adc6cf")
    stack.add_child(eyebrow)
    title=Label.new()
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",37)
    stack.add_child(title)
    rail=ProgressBar.new()
    rail.custom_minimum_size=Vector2(0,5)
    rail.show_percentage=false
    rail.indeterminate=true
    stack.add_child(rail)
    var caption := Label.new()
    caption.text="Opening showroom…"
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.modulate=Color("#adc6cf")
    stack.add_child(caption)
    hide()

func open(name_on_sign: String, accent: Color) -> void:
    title.text=name_on_sign
    title.modulate=accent
    var progress := StyleBoxFlat.new()
    progress.bg_color=accent
    rail.add_theme_stylebox_override("fill",progress)
    show()
