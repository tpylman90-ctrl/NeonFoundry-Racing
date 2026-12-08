extends CanvasLayer
const FLIGHT := preload("res://scripts/world/hover_flight.gd")
signal closed
signal item_clicked(id: String)
signal delivery_clicked
signal showcase_requested(id: String)

const DATA := preload("res://scripts/market/catalog.gd")
const INK := Color("#101b25")
const PAPER := Color("#edf3f4")
const MUTE := Color("#a9bac3")
const GOLD := Color("#efbe91")
const CLASSES := ["All","E","D","C","B","A","Exotic"]
var ui: Control
var rows: VBoxContainer
var header: Label
var subhead: Label
var credits: Label
var status: Label
var wallet
var kind := ""
var close_button: Button
var first_action: Button
var maker_row: GridContainer
var maker_buttons := {}
var fleet_maker := "All"
var class_row: HBoxContainer
var class_buttons := {}
var fleet_class := "All"
var touch_mode := false
var armed_button: Button
var armed_index := -1
var armed_at := Vector2.ZERO
var armed_scroll := 0
var scrolling := false

func _ready() -> void:
    layer = 9
    ui = Control.new()
    add_child(ui)
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var shade := ColorRect.new()
    shade.color=Color(0.025,0.047,0.07,.83)
    ui.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var outer := PanelContainer.new()
    outer.add_theme_stylebox_override("panel",_box(INK,Color("#40596b"),10,2))
    ui.add_child(outer)
    outer.anchor_left=.14
    outer.anchor_right=.86
    outer.anchor_top=.075
    outer.anchor_bottom=.925
    var margin := MarginContainer.new()
    for side in ["left","right"]:
        margin.add_theme_constant_override("margin_"+side,22)
    for side in ["top","bottom"]:
        margin.add_theme_constant_override("margin_"+side,15)
    outer.add_child(margin)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation",8)
    margin.add_child(stack)
    var top := HBoxContainer.new()
    stack.add_child(top)
    header = _label(top,"Talon Motors",33,PAPER)
    header.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    credits = _label(top,"0 CR",23,GOLD)
    credits.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    subhead = _label(stack,"FOUNDRY CITY",16,MUTE)
    maker_row=GridContainer.new()
    maker_row.columns=5
    maker_row.add_theme_constant_override("h_separation",4)
    maker_row.add_theme_constant_override("v_separation",4)
    stack.add_child(maker_row)
    for maker: String in ["All"] + DATA.MAKERS:
        var caption: String = DATA.MAKER_BADGES.get(maker,"All makers")
        var chip := _button(maker_row,caption,false,true)
        chip.name="MakerFilter_"+caption.replace(" ","_")
        chip.custom_minimum_size.y=36.
        chip.add_theme_font_size_override("font_size",16)
        chip.tooltip_text=maker if maker!="All" else "Browse all manufacturers"
        chip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        chip.toggle_mode=true
        chip.pressed.connect(_set_fleet_maker.bind(maker))
        if touch_mode: chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
        maker_buttons[maker]=chip
    class_row=HBoxContainer.new()
    class_row.add_theme_constant_override("separation",4)
    stack.add_child(class_row)
    for filter: String in CLASSES:
        var chip := _button(class_row,filter.to_upper(),false,true)
        chip.name="RosterFilter_"+filter
        chip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        chip.toggle_mode=true
        chip.custom_minimum_size.y=39.
        chip.pressed.connect(_set_fleet_class.bind(filter))
        if touch_mode:
            chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
        class_buttons[filter]=chip
    var hr := HSeparator.new()
    stack.add_child(hr)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
    stack.add_child(scroll)
    rows = VBoxContainer.new()
    rows.add_theme_constant_override("separation",8)
    rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    scroll.add_child(rows)
    status = _label(stack,"",17,GOLD)
    status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    close_button = _button(stack,"Back to city",false,true)
    if touch_mode:
        close_button.mouse_filter=Control.MOUSE_FILTER_IGNORE
    close_button.pressed.connect(func(): closed.emit())
    ui.hide()

func open_panel(shop: String, profile) -> void:
    kind=shop
    wallet=profile
    fleet_maker="All"
    fleet_class="All"
    close_button.text="Back to garage" if shop=="garage" else ("Back to road" if shop=="courier" else "Back to shop")
    ui.show()
    refresh("",true)
    if not OS.has_feature("mobile"):
        close_button.grab_focus()

func shut() -> void:
    ui.hide()
    kind=""
    armed_index=-1
    armed_button=null
    scrolling=false

func showing() -> bool:
    return ui!=null and ui.visible

func _button_at(point: Vector2) -> Button:
    if close_button.get_global_rect().has_point(point):
        return close_button
    if maker_row.visible:
        for chip: Button in maker_buttons.values():
            if not chip.disabled and chip.get_global_rect().has_point(point):
                return chip
    if class_row.visible:
        for chip: Button in class_buttons.values():
            if not chip.disabled and chip.get_global_rect().has_point(point):
                return chip
    var view := rows.get_parent() as ScrollContainer
    if not view.get_global_rect().has_point(point):
        return null
    for node in rows.find_children("*","Button",true,false):
        var button := node as Button
        if not button.disabled and button.is_visible_in_tree() and button.get_global_rect().has_point(point):
            return button
    return null

func touch_event(event: InputEvent) -> bool:
    if not touch_mode:
        return false
    var view := rows.get_parent() as ScrollContainer
    if event is InputEventScreenDrag and event.index==armed_index:
        if event.position.distance_to(armed_at)>16.:
            armed_button=null
        if scrolling:
            view.scroll_vertical=armed_scroll+roundi(armed_at.y-event.position.y)
        return scrolling
    if not event is InputEventScreenTouch:
        return false
    if event.pressed and not event.canceled and armed_index==-1:
        armed_index=event.index
        armed_at=event.position
        armed_button=_button_at(event.position)
        scrolling=view.get_global_rect().has_point(event.position)
        armed_scroll=view.scroll_vertical
        return scrolling or armed_button!=null
    if not event.pressed and event.index==armed_index:
        var click := armed_button
        var caught := scrolling or click!=null
        armed_index=-1
        armed_button=null
        scrolling=false
        if not event.canceled and is_instance_valid(click) and click==_button_at(event.position) and event.position.distance_to(armed_at)<=16.:
            click.pressed.emit()
            return true
        return caught
    return false

func _eligible_craft() -> Array:
    if kind=="craft": return DATA.STOCK.craft
    if kind=="garage": return DATA.STOCK.craft.filter(func(id: String) -> bool: return wallet.is_owned(id))
    return []

func _set_fleet_maker(maker: String) -> void:
    if not maker_buttons.has(maker) or maker_buttons[maker].disabled: return
    fleet_maker=maker
    # Preserve a compatible tier filter, otherwise show the maker's whole range.
    var matches := _eligible_craft().any(func(id: String) -> bool: return _matches_maker(id) and _matches_class(id))
    if not matches: fleet_class="All"
    refresh("",true)

func _set_fleet_class(filter: String) -> void:
    if not class_buttons.has(filter) or class_buttons[filter].disabled: return
    fleet_class=filter
    refresh("",true)

func _matches_maker(id: String) -> bool:
    return fleet_maker=="All" or DATA.maker_of(id)==fleet_maker

func _matches_class(id: String) -> bool:
    return fleet_class=="All" or DATA.ITEMS[id].get("vehicle_class","")==fleet_class

func _fleet_rows(ids: Array) -> void:
    var filtered := ids.filter(func(id: String) -> bool: return _matches_class(id) and _matches_maker(id))
    var grouped := DATA.by_maker(filtered)
    if grouped.is_empty():
        _label(rows,"No craft match these filters.",18,MUTE)
        return
    for maker: String in DATA.MAKERS:
        if not grouped.has(maker): continue
        var collection: Array = grouped[maker]
        var brand := HBoxContainer.new()
        brand.name = "Manufacturer_"+String(DATA.MAKER_BADGES[maker])
        brand.set_meta("model_ids",collection)
        rows.add_child(brand)
        var title := _label(brand,maker.to_upper(),20,GOLD)
        title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        var count := _label(brand,"%d MODEL%s"%[collection.size(),"" if collection.size()==1 else "S"],14,MUTE)
        count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        if fleet_maker!="All":
            _label(rows,DATA.MAKER_TAGLINES[maker],15,MUTE)
        for id: String in collection: _item_row(id)

func refresh(result: String = "", reset_scroll := false) -> void:
    var scroll := rows.get_parent() as ScrollContainer
    var kept := 0 if reset_scroll else scroll.scroll_vertical
    for child in rows.get_children():
        rows.remove_child(child)
        child.queue_free()
    first_action=null
    var fleet := _eligible_craft()
    maker_row.visible=kind in ["craft","garage"]
    class_row.visible=maker_row.visible
    var brands := DATA.by_maker(fleet)
    for maker: String in maker_buttons:
        var chip: Button=maker_buttons[maker]
        chip.disabled=maker!="All" and not brands.has(maker)
        chip.set_pressed_no_signal(maker==fleet_maker)
        chip.add_theme_color_override("font_color",GOLD if maker==fleet_maker else PAPER)
    for filter: String in CLASSES:
        var chip: Button=class_buttons[filter]
        chip.disabled=filter!="All" and not fleet.any(func(id: String) -> bool: return _matches_maker(id) and DATA.ITEMS[id].vehicle_class==filter)
        chip.set_pressed_no_signal(filter==fleet_class)
        chip.add_theme_color_override("font_color",GOLD if filter==fleet_class else PAPER)
    credits.text="%d CR"%wallet.balance
    status.text=result
    if kind=="garage":
        header.text="Garage & fleet"
        subhead.text="PLACE GARAGE GOODS OR SWITCH TO AN OWNED CRAFT"
    else:
        var place: Dictionary = DATA.PLACES[kind]
        header.text=place.name
        subhead.text="BROWSE BY MAKER  /  FILTER BY CLASS" if kind=="craft" else place.hint
    if kind=="courier":
        var tile := VBoxContainer.new()
        tile.add_theme_constant_override("separation",12)
        rows.add_child(tile)
        _label(tile,"Exchange Express",29,PAPER)
        var copy := _label(tile,"Pass all four gates on the same boulevard in 105 seconds. Finish at Neon Exchange to earn %d CR. You can replay the route."%DATA.REWARD,19,MUTE)
        copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        first_action=_button(tile,"Start delivery",true,false)
        if touch_mode:
            first_action.mouse_filter=Control.MOUSE_FILTER_IGNORE
        first_action.pressed.connect(func(): delivery_clicked.emit())
        return
    if kind=="craft":
        _fleet_rows(fleet)
    elif kind=="garage":
        if fleet_maker=="All" and fleet_class=="All":
            for id: String in DATA.STOCK.garage: _item_row(id)
        _label(rows,"OWNED CRAFT",16,GOLD)
        _fleet_rows(fleet)
    else:
        for id: String in DATA.STOCK[kind]: _item_row(id)
    scroll.set_deferred("scroll_vertical",kept)

func _item_row(id: String) -> void:
    var item: Dictionary = DATA.ITEMS[id]
    var card := PanelContainer.new()
    card.custom_minimum_size.y=68
    card.add_theme_stylebox_override("panel",_box(Color("#172630"),Color("#354858"),6,1))
    rows.add_child(card)
    var inner := MarginContainer.new()
    for side in ["left","right"]:
        inner.add_theme_constant_override("margin_"+side,10)
    inner.add_theme_constant_override("margin_top",7)
    inner.add_theme_constant_override("margin_bottom",7)
    card.add_child(inner)
    var line := HBoxContainer.new()
    line.add_theme_constant_override("separation",14)
    inner.add_child(line)
    var words := VBoxContainer.new()
    words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    line.add_child(words)
    var suffix := ""
    if item.kind=="upgrade":
        suffix="   %d / 2"%wallet.mods[id]
    var tier: String=item.get("vehicle_class","")
    if not tier.is_empty():
        suffix="   ·   "+("EXOTIC" if tier=="Exotic" else tier+" CLASS")
    _label(words,item.name+suffix,21,PAPER)
    if item.kind=="craft" and not tier.is_empty():
        _label(words,FLIGHT.label(tier),13,MUTE)
    var spec: String=item.get("maker","")
    var role: String=item.get("role","")
    if not spec.is_empty() and not role.is_empty():
        _label(words,spec.to_upper()+"  /  "+role.to_upper(),13,GOLD)
    var small := _label(words,item.description,15,MUTE)
    small.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    var button_text := "Buy · %d CR"%wallet.price(id)
    var disabled := false
    if item.kind=="upgrade":
        button_text="Install · %d CR"%wallet.price(id)
        if int(wallet.mods[id])>=2:
            button_text="Max level"
            disabled=true
    elif wallet.is_owned(id):
        if (item.kind=="paint" and wallet.paint==id) or (item.kind=="craft" and wallet.craft==id):
            button_text="Equipped"
            disabled=true
        elif item.kind=="decor":
            button_text="Store" if wallet.placements[item.slot]==id else "Place"
        else:
            button_text="Equip"
    elif kind=="garage":
        button_text="Not owned"
        disabled=true
    if item.kind=="paint" and wallet.factory_livery() and id!="factory":
        button_text="Factory livery"
        disabled=true
    if kind=="craft" and int(item.price)>0:
        var preview := _button(line,"Show on pad",false,true)
        preview.custom_minimum_size.x=125.
        preview.name="MarketPreview_"+id
        preview.pressed.connect(func(): showcase_requested.emit(id))
        if touch_mode:
            preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var action := _button(line,button_text,not disabled,false)
    action.name="MarketAction_"+id
    action.disabled=disabled
    if touch_mode:
        action.mouse_filter=Control.MOUSE_FILTER_IGNORE
    action.pressed.connect(func(): item_clicked.emit(id))
    if first_action==null and not disabled:
        first_action=action

static func _label(parent: Node, value: String, size: int, tint: Color) -> Label:
    var l := Label.new()
    l.text=value
    l.add_theme_font_size_override("font_size",size)
    l.add_theme_color_override("font_color",tint)
    parent.add_child(l)
    return l

static func _button(parent: Node, value: String, primary: bool, wide: bool) -> Button:
    var b := Button.new()
    b.text=value
    b.custom_minimum_size=Vector2(0 if wide else 166,48)
    b.add_theme_font_size_override("font_size",18)
    b.add_theme_color_override("font_color",PAPER)
    b.add_theme_stylebox_override("normal",_box(Color("#2d4c56") if primary else Color("#253647"),Color("#587783"),6,1))
    b.add_theme_stylebox_override("hover",_box(Color("#3f6370"),GOLD,6,1))
    b.add_theme_stylebox_override("pressed",_box(Color("#345563"),GOLD,6,1))
    b.add_theme_stylebox_override("disabled",_box(Color("#202e36"),Color("#2e414b"),6,1))
    parent.add_child(b)
    return b

static func _box(color: Color,border: Color, radius: int, stroke: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color=color
    s.border_color=border
    s.set_corner_radius_all(radius)
    s.set_border_width_all(stroke)
    return s
