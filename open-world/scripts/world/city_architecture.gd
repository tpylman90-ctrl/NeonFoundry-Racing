extends RefCounted
## Original architecture kit. Units are meters; variants are shared with Blender export.
const B := preload("res://scripts/world/city_batch.gd")
const ART := preload("res://scripts/world/city_art.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
# name, massing, window rhythm, roof treatment, nominal height, painted exterior, glazing tone.
const BANK := [
    [
        ["Press Boiler Hall",0,1,2,18.,"#9f6b55","#345264"], ["Copper Pattern Works",1,3,1,14.,"#a76a52","#394352"],
        ["Stamping Court",2,1,5,15.,"#7c5b52","#40535b"], ["Rivet Stack",3,0,2,30.,"#95695d","#343f4e"],
        ["Forge Annex",4,3,3,16.,"#886958","#314a56"], ["Foundry Pair",5,1,4,23.,"#9d7861","#2e4954"],
        ["Dry Paint Kiln",6,2,0,21.,"#a17864","#4e423d"], ["Freight Switchhouse",7,4,1,13.,"#735750","#36434b"],
    ],[
        ["Palm Court",4,0,3,20.,"#ad9e76","#395c51"], ["Sandstone Walkup",0,0,0,16.,"#bcae8c","#4d5e57"],
        ["Palm Conservatory",2,2,5,13.,"#bdad91","#467e73"], ["Terrace Residences",3,2,3,27.,"#a49276","#405c54"],
        ["Botanical Library",7,4,3,18.,"#c4b894","#47695c"], ["Galleria Apartments",5,1,4,31.,"#afa382","#496b62"],
        ["Pavilion Hotel",6,0,0,24.,"#c2b59c","#4c6464"], ["Orchard Market",1,4,1,12.,"#ad987a","#5a6a53"],
    ],[
        ["Signal Media Tower",3,2,4,66.,"#7c638d","#35274c"], ["Violet Arcade",4,4,5,32.,"#806b8d","#463756"],
        ["Exchange Stack",6,1,4,57.,"#6f718f","#393d68"], ["Lantern Hotel",0,0,0,40.,"#927895","#48365c"],
        ["Meridian Link Offices",5,2,2,67.,"#686780","#334064"], ["Spectrum Forum",7,3,3,35.,"#776c89","#49345a"],
        ["Pixel Gallery",2,4,5,28.,"#92778d","#422e59"], ["East Signal Exchange",1,1,1,43.,"#686082","#404074"],
    ],[
        ["Harbor Pump House",0,3,2,19.,"#6c8184","#2d4c52"], ["Tidal Sheet Works",1,3,1,17.,"#68878c","#314e56"],
        ["Depot Crane Workshop",2,4,5,17.,"#567579","#214d58"], ["Quay Dispatch Offices",3,1,4,33.,"#65858b","#2c555d"],
        ["Net Loft",4,0,3,14.,"#627b79","#374c4d"], ["Twin Cold Stores",5,3,4,24.,"#77969c","#385f61"],
        ["Lockhouse A",7,2,0,18.,"#6e8789","#24535a"], ["Breakwater Silo",6,1,2,27.,"#516d74","#335660"],
    ],[
        ["North Loop Spire",3,2,4,100.,"#9aabc3","#355674"], ["Crown Terraces",6,0,3,76.,"#8f9eaf","#405a73"],
        ["Cascade Residences",4,0,0,62.,"#aeb9cb","#486376"], ["Twin Horizon",5,2,4,89.,"#8294af","#374b6d"],
        ["Ridge Civic Forum",7,4,5,44.,"#acb7c3","#46687e"], ["Night Transmitter",0,2,2,83.,"#8897b2","#344c6c"],
        ["Summit Walk",2,1,3,51.,"#adb4c7","#416079"], ["Stepped Vista",1,1,0,70.,"#8f9cb6","#364f73"],
    ]
]
const SIGNATURE := [
    [0,1,-49.,137.,29.,22.,20.], [1,2,-309.,273.,34.,27.,21.],
    [2,0,-65.,436.,41.,36.,80.], [3,2,311.,583.,28.,25.,20.],
    [4,0,54.,1009.,34.,36.,112.],
]
const EXTRA := [
    [0,3,65.,141.,20.,21.,32.], [0,7,43.,253.,18.,22.,12.], [0,4,-36.,273.,19.,17.,14.],
    [1,1,-402.,155.,18.,16.,12.], [1,4,-325.,312.,21.,15.,16.],
    [1,7,-393.,351.+35.,19.,18.,12.], [2,6,31.,456.,19.,19.,20.],
    [2,1,-92.,573.,22.,18.,25.], [2,5,122.,573.,21.,23.,27.],
    [2,3,-205.,572.,22.,22.,28.], [3,4,302.,476.,19.,18.,14.],
    [3,1,309.,667.,22.,24.,16.], [3,0,209.,617.,17.,19.,15.],
    [3,3,389.,757.,22.,22.,27.], [4,4,-36.,790.,22.,24.,31.],
    [4,6,72.,953.,22.,20.,36.], [4,1,-52.,966.,25.,26.,52.],
    [4,2,-208.,979.,22.,21.,40.], [4,7,-403.,962.,23.,21.,48.],
]
const WALL_TRIM := [Color("#d09260"),Color("#dec69b"),Color("#b082b5"),Color("#77b8bc"),Color("#bed0e8")]
const NIGHT := [Color("#ffc879"),Color("#e2e8a6"),Color("#f2a8e3"),Color("#a0fff2"),Color("#b4d9ff")]
const STEEL := Color("#43545e")
const DARK := Color("#273441")
static var roads := PLAN.edges()

static func layout_at(c: Vector2i) -> Array:
    var anchors: Array=[]
    for row in SIGNATURE+EXTRA:
        var p := Vector2(row[2],row[3])
        if PLAN.cell_for(p)==c and safe(p,Vector2(row[4],row[5])):
            anchors.append(row)
    return anchors

static func safe(p: Vector2, dim: Vector2) -> bool:
    var pad := dim*.5+Vector2(2.4,2.4)
    if p.x-pad.x < PLAN.CANAL_R and p.x+pad.x > PLAN.CANAL_L:
        return false
    if not SHOPS.outside_shops(Vector3(p.x,0,p.y),pad.x,pad.y):
        return false
    for e in roads:
        var a: Vector2=e.a
        var b: Vector2=e.b
        var n := Geometry2D.get_closest_point_to_segment(p,a,b)
        var t := Vector2(p.x-n.x,p.y-n.y).abs()
        if t.x<pad.x+e.width*.5+.6 and t.y<pad.y+e.width*.5+.6:
            return false
    return true

static func in_landmark_forecourt(p: Vector2) -> bool:
    # Keep Afterdark's storefront signs and pedestrian staging in front, not inside an infill lot.
    for loc: Vector2 in [Vector2(-20,127),Vector2(-335,264),Vector2(-21,413),Vector2(302,558),Vector2(23,998)]:
        if p.distance_to(loc)<25.0:
            return true
    return false

static func describe(d: int,index: int) -> String:
    return BANK[d][index][0]

static func box(a: Array, p: Vector3,x:float,y:float,z:float,c:Color,basis:Basis=Basis.IDENTITY) -> void:
    B.add(a,p,Vector3(x,y,z),c,basis)

static func mass(skin: Dictionary, at: Vector3,w:float,h:float,l:float,wall: Color, fence:bool=true) -> void:
    box(skin.shell,at+Vector3.UP*h*.5,w,h,l,wall)
    if fence: skin.hulls.append([at+Vector3.UP*h*.5,Vector3(w,h,l)])
    box(skin.shell,at+Vector3.UP*(h+.12),w+.47,.37,l+.46,wall.darkened(.38))

static func skin(d: int, index: int, p: Vector3, w:float, h:float, l:float, seed: int) -> Dictionary:
    var a := {"shell":[],"trim":[],"glow":[],"glass":[],"hulls":[],"roof":[]}
    var row: Array=BANK[d][index]
    var wall := Color(row[5]).lightened(float(posmod(seed,9)-4)*.035)
    var shade := Color(row[6])
    var accent: Color=WALL_TRIM[d]
    var pattern: int=row[2]
    var roof: int=row[3]
    var style: int=row[1]
    var top := p+Vector3.UP*h
    var roof_pad := Vector2(w,l)
    var plinth_h := minf(3.7,h*.23)
    match style:
        0: # Slab with a narrow vertical staff/service core.
            mass(a,p,w,h,l,wall)
            mass(a,p+Vector3(w*.38,0.,-l*.38),w*.23,h*1.09,l*.25,wall.darkened(.18))
        1: # Long uneven sawtooth hall, distinct skyline even at silhouette range.
            mass(a,p,w,h*.76,l,wall)
            for k in 4:
                var x := (k-1.5)*w*.23
                var tall := h*(.105+(k%2)*.038)
                box(a.shell,p+Vector3(x,h*.79+tall*.5,-l*.04),w*.20,tall,l*.84,wall.lightened(.14),
                    Basis(Vector3.FORWARD,.19))
                box(a.glass,p+Vector3(x+w*.080,h*.82+tall*.45,l*.389),w*.034,tall*.58,.12,shade)
            top=p+Vector3.UP*(h*.76)
        2: # Open L-plan with a real side court, exposed roof stairs and small lantern.
            mass(a,p+Vector3(-w*.28,0.,0.),w*.45,h,l,wall)
            mass(a,p+Vector3(w*.18,0.,-l*.26),w*.48,h*.56,l*.47,wall.darkened(.12))
            roof_pad=Vector2(w*.43,l)
            top=p+Vector3(-w*.28,h,0)
        3: # Tall, offset, tiered tower sitting above a usable-width podium.
            mass(a,p,w,h*.24,l,wall.darkened(.10))
            mass(a,p+Vector3(-w*.095,h*.24,l*.03),w*.69,h*.50,l*.75,wall)
            mass(a,p+Vector3(w*.055,h*.74,-l*.065),w*.47,h*.26,l*.53,wall.lightened(.08))
            facade(a,p+Vector3(-w*.095,h*.24,l*.03),w*.69,h*.50,l*.75,shade,accent,d,pattern,seed+8,false)
            facade(a,p+Vector3(w*.055,h*.74,-l*.065),w*.47,h*.26,l*.53,shade,accent,d,pattern,seed+4,false)
            roof_pad=Vector2(w*.47,l*.53)
            top=p+Vector3(w*.055,h,-l*.065)
        4: # Two offset wings and street-side balconies.
            mass(a,p+Vector3(-w*.265,0.,0.),w*.47,h*.75,l*.95,wall)
            mass(a,p+Vector3(w*.24,0.,-l*.13),w*.54,h,l*.70,wall.lightened(.09))
            top=p+Vector3(w*.24,h,-l*.13)
            roof_pad=Vector2(w*.54,l*.70)
        5: # Two towers separated by an honest gap, bridged above the roadway-free lot.
            for s: int in [-1,1]:
                var y: float=h*(.93 if s<0 else .76)
                var q := p+Vector3(s*w*.27,0.,s*l*.11)
                mass(a,q,w*.34,y,l*.66,wall.lightened(.12 if s>0 else 0.))
                facade(a,q,w*.34,y,l*.66,shade,accent,d,pattern,seed+s,false)
            box(a.shell,p+Vector3(0.,h*.59,0.),w*.46,minf(4.,h*.22),l*.27,wall.darkened(.20))
            box(a.glass,p+Vector3(0.,h*.59,l*.141),w*.39,minf(2.4,h*.14),.12,shade.lightened(.30))
            top=p+Vector3(-w*.27,h*.93,-l*.11)
            roof_pad=Vector2(w*.34,l*.66)
        6: # Broad terraces with recessed maintenance garden.
            mass(a,p,w,h*.37,l,wall)
            mass(a,p+Vector3(-w*.09,h*.37,-l*.11),w*.80,h*.34,l*.76,wall.lightened(.09))
            mass(a,p+Vector3(-w*.20,h*.71,-l*.21),w*.57,h*.29,l*.54,wall.lightened(.17))
            facade(a,p+Vector3(-w*.09,h*.37,-l*.11),w*.80,h*.34,l*.76,shade,accent,d,pattern,seed+7,false)
            facade(a,p+Vector3(-w*.20,h*.71,-l*.21),w*.57,h*.29,l*.54,shade,accent,d,pattern,seed+13,false)
            roof_pad=Vector2(w*.57,l*.54)
            top=p+Vector3(-w*.20,h,-l*.21)
        7: # Corner pavilion with two cantilevered volumes and a monitor roof.
            mass(a,p,w*.79,h*.70,l,wall)
            mass(a,p+Vector3(w*.099,h*.70,-l*.087),w*.70,h*.30,l*.77,wall.lightened(.25),false)
            mass(a,p+Vector3(-w*.40,0.,l*.30),w*.12,h*.70,l*.15,wall.darkened(.12))
            roof_pad=Vector2(w*.70,l*.77)
            top=p+Vector3(w*.099,h,-l*.087)
    match style:
        0: facade(a,p,w,h,l,shade,accent,d,pattern,seed,true)
        1: facade(a,p,w,h*.76,l,shade,accent,d,pattern,seed,true)
        2:
            facade(a,p+Vector3(-w*.28,0.,0.),w*.45,h,l,shade,accent,d,pattern,seed,true)
            facade(a,p+Vector3(w*.18,0.,-l*.26),w*.48,h*.56,l*.47,shade,accent,d,pattern,seed+3,true)
        3: facade(a,p,w,h*.24,l,shade,accent,d,pattern,seed,true)
        4:
            facade(a,p+Vector3(-w*.265,0.,0.),w*.47,h*.75,l*.95,shade,accent,d,pattern,seed,true)
            facade(a,p+Vector3(w*.24,0.,-l*.13),w*.54,h,l*.70,shade,accent,d,pattern,seed+2,true)
        5: ground(a,p,w,plinth_h,l*.3,shade,accent,d,pattern,seed)
        6: facade(a,p,w,h*.37,l,shade,accent,d,pattern,seed,true)
        7: facade(a,p,w*.79,h*.70,l,shade,accent,d,pattern,seed,true)
    roof_detail(a,top,roof_pad,roof,wall,accent,d,seed)
    civic_profile(a,d,index,p,w,h,l,wall,accent)
    return a

static func facade(a:Dictionary,p:Vector3,w:float,h:float,l:float,shade:Color,trim:Color,
        d:int,pattern:int,seed:int,has_ground:bool) -> void:
    var start := minf(3.5,h*.32)
    var levels := clampi(roundi((h-start)/4.3),1,11)
    var lift := (h-start)/float(levels)
    for side in 4:
        var angle := float(side)*PI*.5
        var right := Vector3.RIGHT.rotated(Vector3.UP,angle)
        var normal := Vector3.BACK.rotated(Vector3.UP,angle)
        var basis := Basis(Vector3.UP,angle)
        var span := w if side%2==0 else l
        var depth := l if side%2==0 else w
        var face := p+normal*(depth*.5+.06)
        var pane_h := minf(lift*.66,3.33)
        if has_ground and side%2==0:
            ground_face(a,face,span,shade,trim,d,pattern,seed+side,right,normal,basis)
        for i in levels:
            var y := start+lift*(i+.48)
            var line := face+Vector3.UP*y
            var step := float(posmod(seed+i*3+side,7)-3)
            match pattern:
                0,1:
                    var horizontal := span*(.89 if pattern==1 else .85)
                    box(a.glass,line,horizontal,pane_h*.75,.105,shade.lightened(step*.03),basis)
                    box(a.trim,line+Vector3.DOWN*(pane_h*.48)+normal*.23,horizontal+.20,.16,.54,trim.darkened(.33),basis)
                    if (i+side+seed)%3!=0:
                        var x := (float(posmod(seed+i*5+side,8))*.103-.37)*horizontal
                        box(a.glow,line+right*x+normal*.060,minf(horizontal*.148,3.9),pane_h*.53,.035,NIGHT[d].darkened(.32),basis)
                2:
                    for j in 3:
                        var bx := (j-1)*span*.28
                        var eye := line+right*bx
                        box(a.glass,eye,span*.21,pane_h,.102,shade.lightened(step*.027),basis)
                        if posmod(seed+i+j*3+side,5)==1:
                            box(a.glow,eye+normal*.060,span*.127,pane_h*.76,.034,NIGHT[d].darkened(.25),basis)
                3:
                    var wide := span*.30
                    for j: float in [-1.,1.]:
                        var eye := line+right*j*span*.254
                        box(a.glass,eye,wide,pane_h*.78,.108,shade,basis)
                        if posmod(seed+i+side,4)!=0:
                            box(a.trim,eye+normal*.097+Vector3.DOWN*pane_h*.43,wide+.25,.22,.28,trim.darkened(.45),basis)
                    if i%3==1:
                        box(a.glow,line+normal*.072,span*.14,pane_h*.44,.036,NIGHT[d].darkened(.26),basis)
                4:
                    var offset := step*.034*span
                    var eye := line+right*offset
                    box(a.glass,eye,span*.78,pane_h*.91,.112,shade,basis)
                    if i%2==0:
                        box(a.trim,eye+normal*.10+Vector3.DOWN*pane_h*.48,span*.79,.27,.42,trim,basis)
                    box(a.glow,eye+right*span*.17+normal*.069,span*.102,pane_h*.61,.031,NIGHT[d].darkened(.32),basis)
        # Vertical profiles extend beyond the wall: this reads as depth at road height.
        for j: float in [-.405,.405]:
            box(a.shell,face+right*j*span+Vector3.UP*h*.53+normal*.22,.35,h*.91,.37,trim.darkened(.25),basis)
        if pattern==2 or pattern==3:
            for j: float in [-.145,.145]:
                box(a.shell,face+right*j*span+Vector3.UP*h*.56+normal*.20,.24,h*.86,.29,trim.darkened(.31),basis)

static func ground(a:Dictionary,p:Vector3,w:float,unused:float,depth:float,shade:Color,trim:Color,
        d:int,pattern:int,seed:int) -> void:
    ground_face(a,p+Vector3.BACK*depth*.5,w,shade,trim,d,pattern,seed,Vector3.RIGHT,Vector3.BACK,Basis.IDENTITY)

static func ground_face(a:Dictionary,face:Vector3,w:float,shade:Color,trim:Color,d:int,pattern:int,
        seed:int,right:Vector3,n:Vector3,b:Basis) -> void:
    var count := clampi(int(w/5.5),2,6)
    var step := w*.86/count
    for j in count:
        var at := face+right*(j-(count-1)*.5)*step
        var dock := (d==0 or d==3) and (pattern==1 or pattern==3)
        box(a.trim,at+n*.14+Vector3.UP*.24,step*.91,.46,.49,STEEL,b)
        if dock:
            box(a.trim,at+n*.11+Vector3.UP*1.52,step*.84,2.58,.21,shade.darkened(.28),b)
            for k in 5:
                box(a.trim,at+n*.23+Vector3.UP*(.61+k*.42),step*.78,.067,.066,trim.darkened(.65),b)
        else:
            box(a.glass,at+n*.09+Vector3.UP*1.78,step*.86,2.60,.19,shade.lightened(.17),b)
            box(a.trim,at+n*.23+Vector3.UP*1.75,.12,2.59,.093,trim,b)
            box(a.trim,at+n*.146+Vector3.UP*2.14,step*.90,.075,.34,STEEL,b)
        if (j+seed)%3==0:
            box(a.glow,at+n*.37+Vector3.UP*3.00,step*.54,.098,.10,NIGHT[d].darkened(.16),b)
    if pattern!=3:
        box(a.shell,face+n*.82+Vector3.UP*3.31,w*.94,.23,1.86,trim.darkened(.30),b)
        box(a.glow,face+n*1.79+Vector3.UP*3.27,w*.85,.071,.060,NIGHT[d].darkened(.31),b)
    else:
        for sx: float in [-.39,.39]:
            box(a.trim,face+right*w*sx+n*.49+Vector3.UP*1.70,.27,3.37,.82,trim.darkened(.21),b)

static func roof_detail(a:Dictionary,top:Vector3,span:Vector2,style:int,wall:Color,trim:Color,d:int,seed:int) -> void:
    var r: Array=a.roof
    var w := span.x
    var l := span.y
    match style:
        0: # Stair hut and pitched roof monitor.
            box(r,top+Vector3(-w*.12,.86,l*.07),w*.34,1.72,l*.37,wall.darkened(.16))
            box(r,top+Vector3(-w*.12,1.74,l*.07),w*.40,.22,l*.43,trim.darkened(.34))
            for i in 3:
                box(r,top+Vector3(w*.23,.46,(i-1)*l*.19),minf(w*.19,3.),.93,minf(l*.11,2.),STEEL)
        1: # Turbine housings and tall exhaust.
            for j in 4:
                var x := (j-1.5)*w*.17
                box(r,top+Vector3(x,.49,-l*.16),w*.105,.98,l*.32,STEEL)
                box(r,top+Vector3(x,.98,-l*.16),w*.13,.23,l*.35,trim.darkened(.34))
            box(r,top+Vector3(-w*.32,2.60,-l*.23),minf(1.3,w*.15),5.2,1.22,wall.darkened(.27))
            box(a.glow,top+Vector3(-w*.32,5.29,-l*.23),1.13,.135,1.14,Color("#ff896a"))
        2: # Two flues of unequal height and their steel link.
            for j in 3:
                var x := (j-1)*w*.225
                var h := 3.43+(j%2)*2.39
                box(r,top+Vector3(x,h*.5,l*.02),minf(1.45,w*.15),h,1.28,wall.darkened(.27))
                box(r,top+Vector3(x,h-.28,l*.02),1.53,.32,1.37,trim)
                box(a.glow,top+Vector3(x,h+.08,l*.02),1.11,.19,1.13,Color("#ff9e76"))
            ART.bar(r,top+Vector3(-w*.24,2.41,l*.02),top+Vector3(w*.24,2.41,l*.02),.29,STEEL)
        3: # Roof gardens and a recessed rooftop glass lounge.
            box(r,top+Vector3(0.,.58,-l*.16),w*.58,1.16,l*.35,trim.darkened(.33))
            box(a.glass,top+Vector3(0.,.71,l*.02),w*.51,.77,.10,Color("#445d55"))
            for i in 4:
                var x := (i-1.5)*w*.21
                box(r,top+Vector3(x,.36,l*.32),w*.13,.74,l*.18,trim)
                box(r,top+Vector3(x,1.08,l*.32),w*.105,1.14,l*.13,Color("#638373"))
        4: # Trussed tower crown and bright aviation tips.
            var mast_h := 8.5 if d>=2 else 4.5
            box(r,top+Vector3.UP*1.02,w*.71,2.04,l*.68,wall.darkened(.28))
            for side: float in [-1.,1.]:
                var a1 := top+Vector3(side*w*.27,1.55,0.)
                var a2 := top+Vector3(0.,mast_h-.50,0.)
                ART.bar(r,a1,a2,.30,trim)
                box(a.glow,top+Vector3(side*w*.22,2.38,l*.322),.45,.18,.16,NIGHT[d])
            box(r,top+Vector3.UP*mast_h*.59,.35,mast_h*.80,.35,wall.lightened(.23))
            box(a.glow,top+Vector3.UP*mast_h,.65,.32,.65,Color("#ff876b"))
        5: # Saw-glass lantern across a low roof.
            for f in 3:
                var z := (f-1)*l*.235
                box(r,top+Vector3(0.,.62,z),w*.71,1.22,l*.17,trim.darkened(.25),
                    Basis(Vector3.RIGHT,.19))
                box(a.glass,top+Vector3(0.,.68,z+l*.089),w*.65,.73,.094,Color("#416664"))
    a.shell.append_array(r)


static func civic_profile(a:Dictionary,d:int,index:int,p:Vector3,w:float,h:float,l:float,wall:Color,trim:Color) -> void:
    match d:
        0:
            if index!=1: return
            # Two dark flues and a copper exhaust gantry bridge the old shop roofs.
            for x: float in [-.30,.23]:
                box(a.shell,p+Vector3(w*x,h*.79+3.15,-l*.30),1.83,6.25,1.80,wall.darkened(.37))
                box(a.shell,p+Vector3(w*x,h*.79+5.70,-l*.30),2.29,.61,2.31,trim.darkened(.16))
            ART.bar(a.shell,p+Vector3(-w*.30,h*.80+3.95,-l*.30),p+Vector3(w*.23,h*.80+3.95,-l*.30),.49,STEEL)
        1:
            if index!=2: return
            # A glass conservatory in the courtyard makes the low park skyline readable.
            var gx := w*.20
            var gy := minf(h*.33,7.8)
            var gl := l*.44
            box(a.glass,p+Vector3(gx,gy*.35,l*.238),w*.45,gy*.68,gl,Color("#527b71"))
            a.hulls.append([p+Vector3(gx,gy*.35,l*.238),Vector3(w*.44,gy*.68,gl)])
            for side: int in [-1,1]:
                box(a.glass,p+Vector3(gx+side*w*.107,gy*.78,l*.245),w*.244,.15,gl,
                    Color("#628579"),Basis(Vector3.FORWARD,side*.34))
                for n in 3:
                    box(a.shell,p+Vector3(gx+side*w*.22,gy*.34,(n-1)*gl*.46+l*.243),.22,gy*.69,.26,trim)
            box(a.shell,p+Vector3(gx,gy*.82,l*.245),.15,.16,gl+.22,trim)
        2:
            if index!=0: return
            # Vertical signal ribbon across the offset media tower.
            var x := -w*.367
            var strip_h := h*.47
            box(a.shell,p+Vector3(x,h*.50,l*.408),w*.15,strip_h,.68,Color("#29263c"))
            for j in 8:
                var tone := NIGHT[2].lerp(Color("#8acbff"),float(j)/14.)
                box(a.glow,p+Vector3(x,h*.30+j*strip_h*.105,l*.422+.35),w*.102,.35+float(j%3)*.32,.09,tone)
            box(a.glow,p+Vector3(x+w*.062,h*.50,l*.422+.35),.091,strip_h*.89,.12,NIGHT[2])
        3:
            if index!=2: return
            # Gantry crane rails and a worker's loading canopy, clear of the bridge.
            var gx := w*.17
            for offset in [-.23,.23]:
                var at := p+Vector3(gx+w*offset,0.,l*.26)
                box(a.shell,at+Vector3.UP*4.84,.42,9.68,.56,trim.darkened(.18))
                ART.bar(a.shell,at+Vector3.UP*1.8,at+Vector3(.67,4.69,0.),.23,STEEL)
            box(a.shell,p+Vector3(gx,9.65,l*.26),w*.51,.57,1.18,Color("#bc8b65"))
            box(a.trim,p+Vector3(gx,7.77,l*.26),.51,2.48,.48,STEEL)
            box(a.glow,p+Vector3(gx,9.36,l*.82*.5),w*.38,.082,.105,NIGHT[3])
        4:
            if index!=0: return
            # Crown extensions step inwards toward the tower mast.
            for side: int in [-1,1]:
                var x := side*w*.22
                var low := p+Vector3(x,h*.78,l*.22)
                var shoulder := p+Vector3(x*.73,h*.976,l*.182)
                var peak := p+Vector3(w*.052,h+6.7,-l*.065)
                ART.bar(a.shell,low,shoulder,1.05,trim)
                ART.bar(a.shell,shoulder,peak,.53,trim)
                ART.bar(a.glow,shoulder+Vector3.BACK*.32,peak+Vector3.BACK*.32,.11,NIGHT[4])
            box(a.glow,p+Vector3(w*.055,h*.971,l*.209),w*.38,.14,.17,NIGHT[4])
