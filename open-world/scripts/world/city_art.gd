extends RefCounted
const B := preload("res://scripts/world/city_batch.gd")
const CODE := preload("res://scripts/world/city_layout.gd")
const STEEL := Color("#344854")
const RUBBER := Color("#22303c")
const QUAY := Color("#657983")
const IVORY := Color("#c2beb0")
const BRASS := Color("#b87953")
const AMBER := Color("#ffc483")
const AQUA := Color("#76eef1")
const MAGENTA := Color("#e593da")
const COPPER_ROOF := Color("#98664d")

static func bar(a: Array, p: Vector3, q: Vector3, width: float, tint: Color, depth: float = -1.) -> void:
    var v := q-p
    var z := v.normalized()
    var up := Vector3.FORWARD if absf(z.dot(Vector3.UP)) > .97 else Vector3.UP
    var x := up.cross(z).normalized()
    B.add(a,(p+q)*.5,Vector3(width,depth if depth>0 else width,v.length()),tint,Basis(x,z.cross(x).normalized(),z))

static func facade(d: int, far: Array, detail: Array, glow: Array, at: Vector3, w: float, h: float, l: float,
        tint: Color, rng: RandomNumberGenerator, at_lot: int) -> void:
    var accent: Color = CODE.COLORS[d]
    var sd := [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK]
    var panel_gap := 7. if d in [0,1,3] else 5.8
    if d==0 and at_lot%2==0:
        # Low industrial shed roofs with exposed steel pitch and clerestory.
        for s in [-1.,1.]:
            var p := at+Vector3(float(s)*w*.25,h+1.35,0)
            var pitch := Basis(Vector3.FORWARD,float(s)*.17)
            B.add(far,p,Vector3(w*.526,.32,l*.97),STEEL.lightened(.29),pitch)
        B.add(far,at+Vector3.UP*(h+2.58),Vector3(.31,.25,l*.99),COPPER_ROOF)
        B.add(far,at+Vector3(-w*.22,h+1.20,-l*.21),Vector3(w*.11,2.20,4.2),STEEL)
    if (d==2 or d==4) and at_lot%2==1:
        var tower := at+Vector3(-w*.25,h+1.2,l*.33)
        B.add(far,tower+Vector3.UP*2.9,Vector3(.48,7.8,.48),STEEL)
        B.add(glow,tower+Vector3.UP*6.90,Vector3(.46,.37,.46),AMBER)
    for index in sd.size():
        var n: Vector3 = sd[index]
        var axis := Vector3.UP.cross(n)
        var length := w if index%2==1 else l
        var depth := l if index%2==1 else w
        var spin := Basis(axis,Vector3.UP,n)
        var count := clampi(roundi(length/panel_gap),2,12)
        var step := length/(count+1)
        var wall := at+n*(depth*.5)
        # Full-height corner pilasters and articulated bases survive the distant view.
        B.add(far,wall+n*.15+Vector3.UP*1.7,Vector3(length*.99,3.4,.55),STEEL,spin)
        B.add(far,wall+n*.34+Vector3.UP*4.1,Vector3(length*.99,.44,.90),accent.darkened(.24),spin)
        if d==0 or d==3:
            B.add(detail,wall+n*.40+Vector3.UP*(h-.47),Vector3(length*.98,.85,.60),QUAY,spin)
            for i in count:
                var lane := float(i+1)*step-length*.5
                var frame := wall+axis*lane+n*.29
                B.add(detail,frame+Vector3.UP*(h*.48),Vector3(.34,h*.94,.54),tint.lightened(.21),spin)
                if (i+at_lot)%3==0 and index in [1,3]:
                    # Deep loading bay silhouette plus individual corrugated ribs.
                    B.add(detail,frame+n*.14+Vector3.UP*2.0,Vector3(step*.78,3.78,.48),RUBBER,spin)
                    B.add(detail,frame+n*.39+Vector3.UP*3.86,Vector3(step*.84,.23,.42),IVORY,spin)
                    for rib in 7:
                        B.add(detail,frame+n*.41+Vector3.UP*(.63+rib*.43),Vector3(step*.73,.055,.08),STEEL.lightened(.18),spin)
                else:
                    B.add(detail,frame+n*.17+Vector3.UP*(h*.66),Vector3(step*.71,1.65,.53),RUBBER,spin)
                    B.add(glow,frame+n*.48+Vector3.UP*(h*.66),Vector3(step*.56,.84,.07),AMBER.darkened(.16 if d==0 else .38),spin)
            continue
        # Recessed storefronts and bronze framing; brighter windows are sparse.
        var head := minf(h*.38,6.65)
        var levels := clampi(roundi(h/6.8),1,10)
        for j in levels:
            var y := head+float(j)*(h-head-2.)/levels
            B.add(detail,wall+n*.11+Vector3.UP*y,Vector3(length*.93,1.8,.32),RUBBER,spin)
            B.add(detail,wall+n*.22+Vector3.UP*(y-.91),Vector3(length*.94,.20,.68),tint.lightened(.22),spin)
            for i in count:
                if (i+j+index+at_lot)%2==0:
                    var win := wall+n*.31+axis*((i+1)*step-length*.5)+Vector3.UP*y
                    var shade := (.18+rng.randf()*.31)
                    var lit := AMBER.lerp(AQUA,.74 if d==4 else .28).darkened(shade)
                    B.add(glow,win,Vector3(step*.53,1.10,.10),lit,spin)
        for i in count:
            var anchor := wall+n*.30+axis*((i+1)*step-length*.5)
            B.add(detail,anchor+Vector3.UP*(h*.53),Vector3(.26,h*.87,.47),tint.lightened(.26),spin)
            if d==2 and i in [0,count-1]:
                B.add(glow,anchor+n*.25+Vector3.UP*(h*.50),Vector3(.105,h*.79,.08),MAGENTA.lerp(AQUA,rng.randf()*.35),spin)
        if index in [1,3]:
            for i in [-1.,0.,1.]:
                var window := wall+n*.57+axis*float(i)*length*.21+Vector3.UP*2.45
                B.add(detail,window,Vector3(length*.183,3.38,.64),STEEL,spin)
                B.add(glow,window+n*.35,Vector3(length*.145,2.89,.045),accent.lightened(.21),spin)
                B.add(detail,window+n*.47,Vector3(.20,3.16,.26),BRASS,spin)
            B.add(detail,wall+n*1.27+Vector3.UP*4.26,Vector3(length*.71,.23,2.05),tint.darkened(.39),spin)
            B.add(glow,wall+n*2.29+Vector3.UP*4.23,Vector3(length*.67,.09,.07),accent.lightened(.30),spin)

static func block_street(c: Vector2i, d: int, at: Vector2, lo: Vector2, hi: Vector2, far: Array, detail: Array, glow: Array) -> void:
    var accent: Color = CODE.COLORS[d]
    var curb := Vector3(at.x,0,at.y)
    var w := hi.x-lo.x
    var t := hi.y-lo.y
    # Sidewalk joints, benches, bollards and lighting are street-range batches.
    for side in [-1.,1.]:
        for i in 5:
            var offset := (float(i)/4.-.5)*t*.9
            var p := curb+Vector3(float(side)*(w*.5-1.9),0,offset)
            B.add(detail,p+Vector3.UP*.065,Vector3(3,.045,.10),STEEL.lightened(.29))
            if i%2==0:
                B.add(detail,p+Vector3.UP*.51,Vector3(.21,1.02,.21),STEEL)
                B.add(glow,p+Vector3.UP*.90,Vector3(.23,.11,.23),accent.lightened(.41))
            if i in [1,3]:
                var streetlight := p+Vector3(float(side)*-.8,0,0)
                B.add(detail,streetlight+Vector3.UP*2.76,Vector3(.21,5.52,.21),STEEL)
                bar(detail,streetlight+Vector3.UP*5.42,streetlight+Vector3(float(side)*1.5,6.04,0),.17,STEEL)
                B.add(glow,streetlight+Vector3(float(side)*1.6,6.02,0),Vector3(.88,.15,.39),AMBER.lerp(AQUA,.2 if d==0 else .7))
        if d==1:
            for i in 3:
                var p := curb+Vector3(float(side)*(w*.5-5),0,(i-1)*t*.31)
                _planter(detail,p,4.5,2.25)
        elif d==2 or d==4:
            var p := curb+Vector3(float(side)*(w*.5-3.25),0,t*.28)
            B.add(detail,p+Vector3.UP*2.10,Vector3(.48,4.2,2.85),RUBBER)
            B.add(glow,p+Vector3(float(side)*.25,2.56,0),Vector3(.11,2.39,2.47),accent.lightened(.26))
            B.add(detail,p+Vector3(float(side)*.31,2.97,0),Vector3(.10,.19,1.87),IVORY)
            B.add(detail,p+Vector3(float(side)*.31,2.48,0),Vector3(.10,.11,1.35),IVORY)
            B.add(detail,p+Vector3(float(side)*.31,2.15,0),Vector3(.10,.11,1.7),IVORY)
    if c.x!=4 and (d==0 or (d==3 and c.y%2==1)):
        _service_pod(far,detail,glow,curb+Vector3(-6,0,-t*.34),accent)

static func _planter(detail: Array, p: Vector3, w: float, l: float) -> void:
    B.add(detail,p+Vector3.UP*.22,Vector3(w,.44,l),STEEL.lightened(.33))
    B.add(detail,p+Vector3.UP*.45,Vector3(w*.91,.12,l*.80),Color("#475d42"))
    for s in [-1.,1.]:
        B.add(detail,p+Vector3(float(s)*w*.32,.83,0),Vector3(w*.23,.94,l*.68),Color("#647e56"))
    B.add(detail,p+Vector3(0,.55,-l*.47),Vector3(w*.79,.12,.31),BRASS)

static func _service_pod(far: Array, detail: Array, glow: Array, p: Vector3, accent: Color) -> void:
    B.add(far,p+Vector3.UP*2.1,Vector3(6.4,4.2,4.0),RUBBER)
    B.add(detail,p+Vector3(0,3.75,-2.09),Vector3(5.68,.50,.27),accent)
    for n in 9:
        B.add(detail,p+Vector3(-2.42+n*.6,1.95,-2.13),Vector3(.08,2.7,.22),STEEL.lightened(.18))
    B.add(glow,p+Vector3(0,3.78,-2.29),Vector3(4.9,.074,.11),AMBER)

static func waterside(detail: Array, glow: Array, z: float, near_z: float, far_z: float, i: int) -> void:
    var run := far_z-near_z
    for side in [-1.,1.]:
        var x := CODE.CANAL_L+2.5 if side<0 else CODE.CANAL_R-2.5
        var p := Vector3(x,.16,z)
        B.add(detail,p,Vector3(4.1,.57,run*.67),QUAY.darkened(.25))
        B.add(detail,p+Vector3.UP*.31,Vector3(4.35,.15,run*.68),QUAY)
        for j in 9:
            var q := p+Vector3(float(side)*-1.75,.55,(j-4)*run*.071)
            B.add(detail,q,Vector3(.28,.70,.31),STEEL)
            B.add(glow,q+Vector3.UP*.31,Vector3(.29,.09,.32),AMBER)
        if i%2==0:
            var crane := p + Vector3(float(side)*2.1,0,-run*.21)
            B.add(detail,crane+Vector3.UP*4.7,Vector3(.69,9.4,.69),BRASS)
            bar(detail,crane+Vector3.UP*9.,crane+Vector3(float(side)*-6.8,10.3,0),.45,BRASS)
            bar(detail,crane+Vector3.UP*6.,crane+Vector3(float(side)*-4.2,9.85,0),.22,STEEL)
            B.add(glow,crane+Vector3(float(side)*-6.8,10.4,0),Vector3(.46,.16,.43),AMBER)
