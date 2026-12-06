extends CanvasLayer

signal selected(key:String)
var block:Control
var title:Label
var body:Label
var options:VBoxContainer
var buttons:Array[Button]=[]

func _ready()->void:
    layer=18
    block=Control.new()
    block.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(block)
    var shade:=ColorRect.new()
    shade.color=Color("#101b24e9")
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    block.add_child(shade)
    var c:=CenterContainer.new()
    c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    block.add_child(c)
    var panel:=PanelContainer.new()
    panel.custom_minimum_size.x=410
    c.add_child(panel)
    var pad:=MarginContainer.new()
    for side in ["left","right","top","bottom"]:
        pad.add_theme_constant_override("margin_"+side,22)
    panel.add_child(pad)
    var col:=VBoxContainer.new()
    col.add_theme_constant_override("separation",10)
    pad.add_child(col)
    title=Label.new()
    title.add_theme_font_size_override("font_size",28)
    col.add_child(title)
    body=Label.new()
    body.custom_minimum_size.x=410
    body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    body.add_theme_font_size_override("font_size",17)
    col.add_child(body)
    options=VBoxContainer.new()
    options.add_theme_constant_override("separation",8)
    col.add_child(options)
    block.hide()

func showing()->bool:
    return is_instance_valid(block) and block.visible

func open(heading:String,desc:String,choices:Array)->void:
    title.text=heading
    body.text=desc
    for old in options.get_children():
        options.remove_child(old)
        old.queue_free()
    buttons.clear()
    var entries:=choices.duplicate()
    entries.append(["close","Close"])
    for item in entries:
        var button:=Button.new()
        button.text=item[1]
        button.custom_minimum_size.y=51
        button.add_theme_font_size_override("font_size",19)
        button.set_meta("key",item[0])
        var key:String=item[0]
        button.pressed.connect(func(): selected.emit(key))
        options.add_child(button)
        buttons.append(button)
    block.show()

func close()->void:
    block.hide()

func touch_event(event:InputEvent)->bool:
    if not showing() or not event is InputEventScreenTouch: return false
    if event.pressed and not event.canceled:
        for b in buttons:
            if b.get_global_rect().has_point(event.position):
                selected.emit(str(b.get_meta("key")))
                return true
    return true
