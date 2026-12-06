extends RefCounted
## Large-scale visual hierarchy: walls first, then roofs, then human-sized fittings.
## Entirely within the existing lots, with no added material passes or live lights.
const B := preload("res://scripts/world/city_batch.gd")
const FACADES := [Color("#b38464"),Color("#c4b694"),Color("#b4aaa0"),Color("#879388"),Color("#c1bdb0")]
const ROOFS := [Color("#6e5142"),Color("#6e6251"),Color("#596160"),Color("#547072"),Color("#6b6863")]
const DARK := Color("#3d4644")
const ZINC := Color("#647273")
const HAZARD := Color("#bc914d")
const STONE := Color("#b3a58e")

static func bay(d:Dictionary,p:Dictionary,b:Basis,o:Vector3,x:float,span:float,z:float,depth:float,height:float,n:int) -> float:
    var kind: int=p.style
    var district: int=p.district
    var pattern := posmod(int(p.seed)+n*7,4)
    var f := z-depth*.5
    var end := z+depth*.5
    var w := span-.42
    var wall: Color=FACADES[district].lerp(ROOFS[district],.14*pattern)
    var frame: Color=ROOFS[district].lightened(.08)
    var landing := .84+pattern*.09 if kind!=1 else .34+pattern*.10
    var entry_x:=x+span*.21 if kind!=1 else x
    var opening := (minf(1.47,span*.27) if kind!=1 else span*.70)*.5
    var sill := 2.84 if kind!=1 else 3.12
    var left := x-w*.5
    var right := x+w*.5
    var l_edge := entry_x-opening
    var r_edge := entry_x+opening

    _solid(d,b,o,Vector3(x,height*.5,(f+landing+end)*.5),Vector3(w,height,end-f-landing),wall)
    _solid(d,b,o,Vector3((left+l_edge)*.5,height*.5,f+landing*.5),Vector3(l_edge-left,height,landing),wall)
    _solid(d,b,o,Vector3((r_edge+right)*.5,height*.5,f+landing*.5),Vector3(right-r_edge,height,landing),wall)
    _solid(d,b,o,Vector3(entry_x,(sill+height)*.5,f+landing*.5),Vector3(2.*opening,height-sill,landing),wall.darkened(.10))
    # Deep charcoal liners make the recess legible even without a shadow map.
    for side: float in [-1.,1.]:
        _put(d.detail,b,o,Vector3(entry_x+side*(opening-.029),sill*.5,f+landing*.49),Vector3(.051,sill-.02,landing*.99),frame.darkened(.38))
    _put(d.detail,b,o,Vector3(entry_x,.119,f+landing*.45),Vector3(2.*opening-.045,.14,landing+.06),STONE.darkened(.15))
    _put(d.detail,b,o,Vector3(entry_x,sill-.036,f+landing*.50),Vector3(2.*opening-.05,.052,landing-.02),DARK)
    # Plinth breaks, heavy jambs and true sill overhangs.
    for s: float in [-1.,1.]:
        var j := x+s*(w*.5-.22)
        _put(d.detail,b,o,Vector3(j,height*.49,f-.104),Vector3(.31,height*.92,.32),wall.lerp(frame,.33))
        _put(d.detail,b,o,Vector3(j,.42,f-.15),Vector3(.44,.71,.36),frame.darkened(.06))
    _put(d.detail,b,o,Vector3(x,height-.33,f-.104),Vector3(w*.99,.115,.28),STONE.darkened(.13))
    _put(d.detail,b,o,Vector3(x,height-.19,f-.195),Vector3(w+.08,.12,.29),frame.darkened(.06))
    if kind==1:
        # Sawtooth roof monitor and a sheet-metal cap form a warehouse silhouette at speed.
        var width := span*.68
        var monitor_y := height+.59+pattern*.13
        _put(d.far,b,o,Vector3(x+span*.08,monitor_y-.25,z+.53),Vector3(width,.82,depth*.34),frame)
        _put(d.far,b,o,Vector3(x+span*.08,monitor_y+.27,z+.53),Vector3(width+.14,.12,depth*.45),
            frame.lightened(.14),Basis(Vector3.RIGHT,-.32))
        _put(d.glass,b,o,Vector3(x+span*.08,monitor_y-.12,z+.53-depth*.173),Vector3(width*.86,.34,.11),Color("#536966"))
        for s: float in [-1.,0.,1.]:
            _put(d.detail,b,o,Vector3(x+span*.08+s*width*.24,monitor_y-.12,z+.46-depth*.173),Vector3(.062,.41,.09),ZINC)
        if n%2==0:
            var v := span*.26
            _put(d.far,b,o,Vector3(x+v,height+1.00,z+depth*.25),Vector3(.38,1.93,.42),ZINC.darkened(.13))
            _put(d.detail,b,o,Vector3(x+v,height+2.00,z+depth*.25),Vector3(.55,.11,.57),DARK)
    elif kind==4:
        # Residential terraces and a varied chimney/roof room rhythm.
        _put(d.far,b,o,Vector3(x,height+.28,z),Vector3(w*.91,.52,depth*.90),frame.darkened(.11))
        _put(d.far,b,o,Vector3(x+w*.18,height+.80,z+.56),Vector3(w*.31,1.14,depth*.51),wall.darkened(.08))
        _put(d.far,b,o,Vector3(x+w*.18,height+1.40,z+.56),Vector3(w*.37,.14,depth*.59),frame)
        _balcony(d,b,o,Vector3(x-span*.06,3.73,f-.43),span*.71,frame)
    else:
        # Different street-facing parapets on adjoining shops; service volumes stay behind them.
        var height_extra := [.48,1.18,.76,.39][pattern] as float
        var offset := (pattern-1.5)*w*.11
        _put(d.far,b,o,Vector3(x+offset,height+height_extra*.5,f+.34),
            Vector3(w*(.83 if pattern==0 else .64),height_extra,.56),wall.lightened(.03))
        _put(d.far,b,o,Vector3(x+offset,height+height_extra+.049,f+.34),
            Vector3(w*(.83 if pattern==0 else .64)+.17,.10,.78),frame)
        _put(d.far,b,o,Vector3(x-w*.16,height+.47,z+.42),Vector3(w*.29,.78,depth*.40),wall.darkened(.17))
        _put(d.detail,b,o,Vector3(x-w*.16,height+.89,z+.42),Vector3(w*.32,.11,depth*.46),ZINC)
        # Deep storefront shadowbox, with a lower stone rail and faceted side reveals.
        var store_x := x-span*.17
        var pane_w := span*.47
        _put(d.detail,b,o,Vector3(store_x,.51,f-.22),Vector3(pane_w,.14,.36),STONE)
        _put(d.detail,b,o,Vector3(store_x,3.08,f-.205),Vector3(pane_w,.10,.31),frame.darkened(.10))
        for s: float in [-1.,1.]:
            _put(d.detail,b,o,Vector3(store_x+s*(pane_w*.5-.071),1.80,f-.24),Vector3(.14,2.47,.28),frame)
    return landing

static func public_space(d:Dictionary,p:Dictionary,b:Basis,o:Vector3) -> void:
    var w: float=p.width
    var depth: float=p.depth
    var district: int=p.district
    var shade:Color=ROOFS[district]
    if p.style==2:
        # A split planter terrace and a low stone drinking fountain.
        var back := depth*.22
        for side: float in [-1.,1.]:
            _put(d.detail,b,o,Vector3(side*w*.33,.29,depth*.39),Vector3(w*.25,.42,.38),STONE)
            _put(d.detail,b,o,Vector3(side*w*.33,.50,depth*.39),Vector3(w*.26,.075,.49),shade)
            # Stone plinth, narrow steel lip, dark opaque basin and cross spillway.
            var at := Vector3(side*w*.14,.45,back)
            _put(d.detail,b,o,at,Vector3(1.10,.72,.91),STONE)
            _put(d.detail,b,o,at+Vector3.UP*.37,Vector3(1.22,.105,1.02),shade)
            _put(d.glass,b,o,at+Vector3.UP*.423,Vector3(1.06,.012,.87),Color("#5f8a83"))
            _put(d.detail,b,o,at+Vector3(0,.53,.34),Vector3(.10,.21,.10),ZINC)
    else:
        # Shade fins and an enclosed side return make each shelter read as a real volume.
        for side: float in [-1.,1.]:
            var x := side*w*.36
            _put(d.detail,b,o,Vector3(x,3.39,depth*.10),Vector3(.20,.45,depth*.64),shade)
            for i in 6:
                _put(d.detail,b,o,Vector3(x,3.55-i*.115,-depth*.025),Vector3(.15,.045,depth*.26),ZINC)
            _put(d.glass,b,o,Vector3(x,2.07,depth*.09),Vector3(.13,1.71,depth*.24),Color("#4e676a"))
            _put(d.detail,b,o,Vector3(x,1.10,depth*.09),Vector3(.16,.18,depth*.26),shade)
            _put(d.detail,b,o,Vector3(x*.81,.118,-depth*.31),Vector3(w*.13,.037,.52),HAZARD.lightened(.12))
        _put(d.far,b,o,Vector3(0,4.28,depth*.03),Vector3(w*.63,.26,depth*.42),shade)
        _put(d.far,b,o,Vector3(0,4.45,depth*.03),Vector3(w*.64,.12,depth*.45),shade.lightened(.10))

static func _balcony(d:Dictionary,b:Basis,o:Vector3,p:Vector3,w:float,tint:Color) -> void:
    _put(d.detail,b,o,p,Vector3(w,.23,1.09),STONE.darkened(.17))
    _put(d.detail,b,o,p+Vector3(0,1.02,-.515),Vector3(w,.087,.087),tint)
    _put(d.detail,b,o,p+Vector3(0,.34,-.515),Vector3(w,.065,.067),tint.darkened(.05))
    for n in 9:
        _put(d.detail,b,o,p+Vector3((n-4)*w*.116,.64,-.515),Vector3(.045,.76,.054),DARK)
    for s: float in [-1.,1.]:
        _put(d.detail,b,o,p+Vector3(s*w*.472,1.02,-.13),Vector3(.077,.080,.80),tint)

static func _solid(d:Dictionary,b:Basis,o:Vector3,p:Vector3,s:Vector3,c:Color) -> void:
    _put(d.far,b,o,p,s,c)
    var dims:=Vector3(s.z,s.y,s.x) if absf(b.z.x)>.5 else s
    d.hulls.append([o+b*p,dims])

static func _put(rows:Array,b:Basis,o:Vector3,p:Vector3,s:Vector3,tint:Color,local:=Basis.IDENTITY) -> void:
    B.add(rows,o+b*p,s,tint,b*local)
