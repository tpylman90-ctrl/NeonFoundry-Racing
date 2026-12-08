extends RefCounted

# All amounts are fictional, earned in-game credits. No external checkout.
const PLACES := {
    "craft": {"name":"Talon Motors","hint":"SHOWROOM / FOUNDRY AVENUE","short":"C","position":Vector2(0,211),"color":Color("#efad6d")},
    "upgrade": {"name":"Forge Dynamics","hint":"TUNING / WEST FOUNDRY","short":"U","position":Vector2(-165,257),"color":Color("#8ce0db")},
    "paint": {"name":"Prism Finish","hint":"PAINT / NEON EXCHANGE","short":"P","position":Vector2(0,439),"color":Color("#e6a5dc")},
    "decor": {"name":"Bay & Beam","hint":"GARAGE GOODS / CANAL ROAD","short":"D","position":Vector2(170,591),"color":Color("#bbd9ab")},
    "courier": {"name":"Ion Courier","hint":"SERVICE COURT / PRESS ROW","short":"★","position":Vector2(0,140),"color":Color("#f6d694")},
}
const DELIVERY := [Vector2(0,172),Vector2(0,239),Vector2(0,332),Vector2(0,409)]
const DELIVERY_NAMES := ["Foundry junction","Exchange approach","Transit platform","Exchange depot"]
const REWARD := 650
const DELIVERY_SECONDS := 105.0
# Presentation order only. STOCK.craft stays stable for saves and the showroom.
const MAKERS := [
    "Starter Craft","Axiom Flight Lab","Dunbar Utility","FORGE",
    "Halloway Motor Works","Kestrel Dynamics","Marrow Competition","Merritt Motor Works","Vantage Aeromotive",
]
const MAKER_BADGES := {
    "Starter Craft":"Starter","Merritt Motor Works":"Merritt","Axiom Flight Lab":"Axiom",
    "Dunbar Utility":"Dunbar","FORGE":"FORGE","Halloway Motor Works":"Halloway",
    "Kestrel Dynamics":"Kestrel","Marrow Competition":"Marrow","Vantage Aeromotive":"Vantage",
}
const MAKER_TAGLINES := {
    "Starter Craft":"The open-cockpit original",
    "Merritt Motor Works":"Rally and all-terrain development",
    "Axiom Flight Lab":"Experimental flight and exotic platforms",
    "Dunbar Utility":"Work rigs and off-trail utility",
    "FORGE":"Works prototypes and factory competition",
    "Halloway Motor Works":"Industrial frames and club machines",
    "Kestrel Dynamics":"Flight-led handling and sprint craft",
    "Marrow Competition":"Wide-stance competition chassis",
    "Vantage Aeromotive":"Twin-intake club craft and aero flagships",
}
const TIERS := ["E","D","C","B","A","Exotic"]

static func maker_of(id: String) -> String:
    return ITEMS[id].get("maker","Starter Craft")

static func by_maker(ids: Array) -> Dictionary:
    var groups: Dictionary = {}
    for id: String in ids:
        var maker := maker_of(id)
        if not groups.has(maker): groups[maker]=[]
        groups[maker].append(id)
    for maker: String in groups:
        groups[maker].sort_custom(func(a: String,b: String) -> bool:
            var x: Dictionary = ITEMS[a]
            var y: Dictionary = ITEMS[b]
            var tx := TIERS.find(x.vehicle_class)
            var ty := TIERS.find(y.vehicle_class)
            if tx!=ty: return tx<ty
            if x.price!=y.price: return x.price<y.price
            return x.name.naturalnocasecmp_to(y.name)<0)
    return groups

const ITEMS := {
    "yardbird":{"kind":"craft","name":"Yardbird 01","vehicle_class":"E","description":"Your original open-cockpit starter.","price":0},
    "kite":{"kind":"craft","name":"Kite S2","description":"Low swept body, twin exhausts and a contrasting ivory deck stripe.","price":420,"vehicle_class":"E","maker":"Kestrel Dynamics","role":"Handling"},
    "violet":{"kind":"craft","name":"Violet R9","description":"Weathered violet alloy, low canopy and six rear exhausts. Original livery.","price":560,"factory_livery":true,"vehicle_class":"B","maker":"Marrow Competition","role":"Sprint"},
    "forge07":{"kind":"craft","name":"FORGE 07","vehicle_class":"E","maker":"FORGE","description":"An early works prototype from the top-tier FORGE marque.","price":640,"factory_livery":true,"role":"Prototype","triangles":33644},
    "codex":{"kind":"craft","name":"Vantage Codex","vehicle_class":"E","maker":"Vantage Aeromotive","description":"Purpose-built club racer with twin intakes and exposed turbines.","price":540,"factory_livery":true,"model":"res://assets/craft/roster/Vantage-Codex.glb","length":2.72,"pace":Vector3(1.02,1.04,1.02),"role":"Sprint","triangles":42000},
    "dunbar_yard_tug":{"kind":"craft","name":"Dunbar Yard Tug","vehicle_class":"E","maker":"Dunbar Utility","description":"A converted work tug. Easy to place in a corner, modest on the straight.","price":380,"factory_livery":true,"model":"res://assets/craft/roster/Dunbar-Yard-Tug.glb","length":2.53,"pace":Vector3(.91,.97,1.07),"role":"Grip","triangles":42000},
    "slipstream_d2":{"kind":"craft","name":"Slipstream D2","vehicle_class":"D","description":"Low twin-nose racer tuned for fast approach roads.","price":930,"factory_livery":true,"model":"res://assets/craft/roster/Slipstream-D2.glb","length":2.81,"pace":Vector3(1.09,1.08,1.04),"maker":"Vantage Aeromotive","role":"Sprint","triangles":44000},
    "breakwater_d2":{"kind":"craft","name":"Breakwater D2","vehicle_class":"D","description":"A heavier D-class frame that pulls hard out of tight bends.","price":980,"factory_livery":true,"model":"res://assets/craft/roster/Breakwater-D2.glb","length":2.78,"pace":Vector3(1.055,1.16,.97),"maker":"Halloway Motor Works","role":"Grip","triangles":44000},
    "kestrel_k21":{"kind":"craft","name":"Kestrel K21","vehicle_class":"C","description":"A swept aero racer with quick steering for the pass.","price":1480,"factory_livery":true,"model":"res://assets/craft/roster/Kestrel-K21.glb","length":2.87,"pace":Vector3(1.13,1.16,1.11),"maker":"Kestrel Dynamics","role":"Hybrid","triangles":42000},
    "axiom_x4":{"kind":"craft","name":"Axiom X4","vehicle_class":"Exotic","description":"A twin-hull halo craft with the highest stock top speed.","price":2650,"factory_livery":true,"model":"res://assets/craft/roster/Axiom-X4.glb","length":3.01,"pace":Vector3(1.22,1.23,1.07),"maker":"Axiom Flight Lab","role":"Flight","triangles":42000},
    "dock_runner":{"kind":"craft","name":"Dock Runner","vehicle_class":"E","maker":"Dunbar Utility","role":"Endurance","description":"Long cargo chassis with generous cooling and a low-cost lift system.","price":430,"factory_livery":true,"model":"res://assets/craft/fleet/dock_runner.glb","length":2.7,"triangles":8520,"pace":Vector3(0.971,1.018,1.012)},
    "leadfoot":{"kind":"craft","name":"Leadfoot","vehicle_class":"E","maker":"Halloway Motor Works","role":"Grip","description":"Box section hull with fixed pads and a forgiving suspension tune.","price":465,"factory_livery":true,"model":"res://assets/craft/fleet/leadfoot.glb","length":2.62,"triangles":7352,"pace":Vector3(0.968,1.025,1.060)},
    "riverline":{"kind":"craft","name":"Riverline","vehicle_class":"E","maker":"Halloway Motor Works","role":"Hybrid","description":"Wide industrial float pods that favor low-altitude routes.","price":500,"factory_livery":true,"model":"res://assets/craft/fleet/riverline.glb","length":2.7,"triangles":7284,"pace":Vector3(0.980,1.031,1.035)},
    "gauge":{"kind":"craft","name":"Gauge","vehicle_class":"E","maker":"Vantage Aeromotive","role":"Endurance","description":"Same twin-intake face as Codex with a thicker cooling spine.","price":535,"factory_livery":true,"model":"res://assets/craft/fleet/gauge.glb","length":2.7,"triangles":9524,"pace":Vector3(0.971,1.018,1.012)},
    "shift_boss":{"kind":"craft","name":"Shift Boss","vehicle_class":"E","maker":"Dunbar Utility","role":"Grip","description":"Single-seat utility conversion with high-visibility mechanical fittings.","price":570,"factory_livery":true,"model":"res://assets/craft/fleet/shift_boss.glb","length":2.62,"triangles":7352,"pace":Vector3(0.968,1.025,1.060)},
    "bolt_3":{"kind":"craft","name":"Bolt 3","vehicle_class":"E","maker":"Halloway Motor Works","role":"Sprint","description":"Small production hull with a cheap, replaceable thrust module.","price":605,"factory_livery":true,"model":"res://assets/craft/fleet/bolt_3.glb","length":2.66,"triangles":7104,"pace":Vector3(1.003,1.053,0.977)},
    "peregrine_d":{"kind":"craft","name":"Peregrine D","vehicle_class":"D","maker":"Kestrel Dynamics","role":"Hybrid","description":"Beaked kit racer with adjustable outrigger fins.","price":850,"factory_livery":true,"model":"res://assets/craft/fleet/peregrine_d.glb","length":2.81,"triangles":8164,"pace":Vector3(1.055,1.092,1.049)},
    "trackhand":{"kind":"craft","name":"Trackhand","vehicle_class":"D","maker":"Marrow Competition","role":"Grip","description":"Short canopy with bolt-on rear haunches and a narrow tail strip.","price":890,"factory_livery":true,"model":"res://assets/craft/fleet/trackhand.glb","length":2.73,"triangles":7340,"pace":Vector3(1.043,1.086,1.074)},
    "dustjack":{"kind":"craft","name":"Dustjack","vehicle_class":"D","maker":"Halloway Motor Works","role":"Endurance","description":"Industrial shell with deep dust filters and external heat exchangers.","price":930,"factory_livery":true,"model":"res://assets/craft/fleet/dustjack.glb","length":2.81,"triangles":8576,"pace":Vector3(1.046,1.079,1.026)},
    "vector_club":{"kind":"craft","name":"Vector Club","vehicle_class":"D","maker":"Vantage Aeromotive","role":"Handling","description":"Paired intakes, close-coupled pods, and a short center spine.","price":970,"factory_livery":true,"model":"res://assets/craft/fleet/vector_club.glb","length":2.77,"triangles":8264,"pace":Vector3(1.050,1.090,1.094)},
    "merlin_club":{"kind":"craft","name":"Merlin Club","vehicle_class":"D","maker":"Kestrel Dynamics","role":"Sprint","description":"Narrow prow and broad rear pods built for quick acceleration.","price":1010,"factory_livery":true,"model":"res://assets/craft/fleet/merlin_club.glb","length":2.77,"triangles":7428,"pace":Vector3(1.078,1.114,0.991)},
    "rook":{"kind":"craft","name":"Rook","vehicle_class":"D","maker":"Marrow Competition","role":"Hybrid","description":"Wide rear track with separate mechanical flight controls.","price":1050,"factory_livery":true,"model":"res://assets/craft/fleet/rook.glb","length":2.81,"triangles":7772,"pace":Vector3(1.055,1.092,1.049)},
    "ironwake":{"kind":"craft","name":"Ironwake","vehicle_class":"D","maker":"Halloway Motor Works","role":"Grip","description":"Low raw-metal chassis and reinforced perimeter lifting rails.","price":1090,"factory_livery":true,"model":"res://assets/craft/fleet/ironwake.glb","length":2.73,"triangles":7348,"pace":Vector3(1.043,1.086,1.074)},
    "verge":{"kind":"craft","name":"Verge","vehicle_class":"D","maker":"Vantage Aeromotive","role":"Endurance","description":"Long club racer with visibly replaceable nose and tail duct inserts.","price":1130,"factory_livery":true,"model":"res://assets/craft/fleet/verge.glb","length":2.81,"triangles":9436,"pace":Vector3(1.046,1.079,1.026)},
    "tangent":{"kind":"craft","name":"Tangent","vehicle_class":"C","maker":"Vantage Aeromotive","role":"Sprint","description":"Factory twin-intake architecture and merged underbody lift ducts.","price":1330,"factory_livery":true,"model":"res://assets/craft/fleet/tangent.glb","length":2.85,"triangles":9644,"pace":Vector3(1.128,1.155,1.001)},
    "hyde":{"kind":"craft","name":"Hyde","vehicle_class":"C","maker":"Marrow Competition","role":"Grip","description":"First molded Marrow rear haunches with a thin one-piece tail light.","price":1375,"factory_livery":true,"model":"res://assets/craft/fleet/hyde.glb","length":2.81,"triangles":8228,"pace":Vector3(1.093,1.127,1.084)},
    "harrier":{"kind":"craft","name":"Harrier","vehicle_class":"C","maker":"Kestrel Dynamics","role":"Flight","description":"Tall rear propulsion pods and long flight-control surfaces.","price":1420,"factory_livery":true,"model":"res://assets/craft/fleet/harrier.glb","length":2.85,"triangles":10312,"pace":Vector3(1.112,1.123,1.066)},
    "camber":{"kind":"craft","name":"Camber","vehicle_class":"C","maker":"Vantage Aeromotive","role":"Handling","description":"Short purpose-built fuselage with closely integrated corner pads.","price":1465,"factory_livery":true,"model":"res://assets/craft/fleet/camber.glb","length":2.85,"triangles":9284,"pace":Vector3(1.100,1.131,1.104)},
    "crossbrace":{"kind":"craft","name":"Crossbrace","vehicle_class":"C","maker":"Marrow Competition","role":"Endurance","description":"Broad rear hips and paired removable heat exchanger decks.","price":1510,"factory_livery":true,"model":"res://assets/craft/fleet/crossbrace.glb","length":2.89,"triangles":9540,"pace":Vector3(1.096,1.121,1.036)},
    "saker":{"kind":"craft","name":"Saker","vehicle_class":"C","maker":"Kestrel Dynamics","role":"Sprint","description":"A narrow forward fuselage with rapid thrust response.","price":1555,"factory_livery":true,"model":"res://assets/craft/fleet/saker.glb","length":2.85,"triangles":8516,"pace":Vector3(1.128,1.155,1.001)},
    "highline":{"kind":"craft","name":"Highline","vehicle_class":"C","maker":"Vantage Aeromotive","role":"Hybrid","description":"Long ventral lift channel and deep forward cooling tunnels.","price":1600,"factory_livery":true,"model":"res://assets/craft/fleet/highline.glb","length":2.89,"triangles":9828,"pace":Vector3(1.105,1.133,1.059)},
    "ridgeback":{"kind":"craft","name":"Ridgeback","vehicle_class":"C","maker":"Marrow Competition","role":"Grip","description":"Squat racing hull with visible structural shoulders and a stiff rear.","price":1645,"factory_livery":true,"model":"res://assets/craft/fleet/ridgeback.glb","length":2.81,"triangles":8260,"pace":Vector3(1.093,1.127,1.084)},
    "osprey":{"kind":"craft","name":"Osprey","vehicle_class":"C","maker":"Kestrel Dynamics","role":"Flight","description":"Long open-air racer with high-mounted yaw vanes.","price":1690,"factory_livery":true,"model":"res://assets/craft/fleet/osprey.glb","length":2.85,"triangles":10204,"pace":Vector3(1.112,1.123,1.066)},
    "shrike":{"kind":"craft","name":"Shrike","vehicle_class":"B","maker":"Marrow Competition","role":"Grip","description":"Signature rear haunches and full-width rear lighting.","price":1830,"factory_livery":true,"model":"res://assets/craft/fleet/shrike.glb","length":2.84,"triangles":7784,"pace":Vector3(1.133,1.160,1.091)},
    "gyrfalcon":{"kind":"craft","name":"Gyrfalcon","vehicle_class":"B","maker":"Kestrel Dynamics","role":"Flight","description":"Professional derivative of the K21 with integrated yaw controls.","price":1890,"factory_livery":true,"model":"res://assets/craft/fleet/gyrfalcon.glb","length":2.88,"triangles":9724,"pace":Vector3(1.152,1.156,1.073)},
    "vector_r":{"kind":"craft","name":"Vector R","vehicle_class":"B","maker":"Vantage Aeromotive","role":"Handling","description":"Twin-intake club lineage with a compact professional chassis.","price":1950,"factory_livery":true,"model":"res://assets/craft/fleet/vector_r.glb","length":2.88,"triangles":8760,"pace":Vector3(1.140,1.164,1.111)},
    "ashline":{"kind":"craft","name":"Ashline","vehicle_class":"B","maker":"Marrow Competition","role":"Endurance","description":"Wide shoulders covering dual large-volume endurance radiators.","price":2010,"factory_livery":true,"model":"res://assets/craft/fleet/ashline.glb","length":2.92,"triangles":9076,"pace":Vector3(1.136,1.153,1.043)},
    "osprey_r":{"kind":"craft","name":"Osprey R","vehicle_class":"B","maker":"Kestrel Dynamics","role":"Hybrid","description":"Long-flight lineage with a revised ground-effect deck.","price":2070,"factory_livery":true,"model":"res://assets/craft/fleet/osprey_r.glb","length":2.92,"triangles":8016,"pace":Vector3(1.145,1.166,1.066)},
    "bramble_d4":{"kind":"craft","name":"Bramble D4","vehicle_class":"D","maker":"Merritt Motor Works","role":"All-terrain","description":"Merritt's short-wheelbase trail rig. Ground hover only, with four folding skids for dry, level ground.","price":960,"factory_livery":true,"model":"res://assets/craft/terrain/Bramble-D4-R1.glb","length":2.80,"triangles":25885,"pace":Vector3(.99,1.08,1.10),"driver_eye":Vector3(-.36,1.89,-.02),"landing_rig":"bramble"},
    "dunbar_fieldhand_c3":{"kind":"craft","name":"Dunbar Fieldhand C3","vehicle_class":"C","maker":"Dunbar Utility","role":"All-terrain","description":"A short-bed utility pickup with four telescoping landing skids. Built to stop off the road.","price":1540,"factory_livery":true,"model":"res://assets/craft/terrain/Dunbar-Fieldhand-C3-R4.glb","length":3.00,"triangles":22824,"pace":Vector3(1.04,1.12,1.09),"driver_eye":Vector3(.505,2.007,.18),"landing_rig":"fieldhand"},
    "b2_terrain":{"kind":"craft","name":"B2 Terrain","vehicle_class":"B","maker":"Merritt Motor Works","role":"All-terrain","description":"Abyssal Teal rally utility craft with four articulated-style landing sleds, a full cockpit, and stable low-altitude flight.","price":2080,"factory_livery":true,"model":"res://assets/craft/terrain/B2-Abyssal-Teal.glb","length":3.00,"triangles":12576,"pace":Vector3(1.10,1.15,1.105),"driver_eye":Vector3(.563,2.02,.17),"landing_rig":"b2"},
    "stratum":{"kind":"craft","name":"Stratum","vehicle_class":"B","maker":"Vantage Aeromotive","role":"Endurance","description":"Low-run endurance machine with a longer canopy and sealed ducts.","price":2130,"factory_livery":true,"model":"res://assets/craft/fleet/stratum.glb","length":2.92,"triangles":10060,"pace":Vector3(1.136,1.153,1.043)},
    "nightrail":{"kind":"craft","name":"Nightrail","vehicle_class":"B","maker":"Marrow Competition","role":"Sprint","description":"Narrow centerbody and high-density thrust pack set between wide hips.","price":2190,"factory_livery":true,"model":"res://assets/craft/fleet/nightrail.glb","length":2.88,"triangles":8168,"pace":Vector3(1.168,1.188,1.008)},
    "obsidian":{"kind":"craft","name":"FORGE Obsidian","vehicle_class":"A","maker":"FORGE","role":"Sprint","description":"Black composite body, violet lighting, and a sculpted high-downforce profile.","price":3130,"factory_livery":true,"model":"res://assets/craft/fleet/FORGE-Obsidian.glb","length":2.93,"triangles":44000,"pace":Vector3(1.206,1.219,1.016)},
    "anvil_works":{"kind":"craft","name":"Anvil Works","vehicle_class":"A","maker":"FORGE","role":"Grip","description":"Factory carbon shell shaped around a rigid central chassis.","price":2560,"factory_livery":true,"model":"res://assets/craft/fleet/anvil_works.glb","length":2.89,"triangles":7624,"pace":Vector3(1.171,1.191,1.099)},
    "crucible":{"kind":"craft","name":"Crucible","vehicle_class":"A","maker":"FORGE","role":"Endurance","description":"Factory endurance craft with high-capacity flank heat exchangers.","price":2640,"factory_livery":true,"model":"res://assets/craft/fleet/crucible.glb","length":2.97,"triangles":9036,"pace":Vector3(1.174,1.184,1.051)},
    "codex_rs":{"kind":"craft","name":"Codex RS","vehicle_class":"A","maker":"Vantage Aeromotive","role":"Handling","description":"Codex twin-intake face carried into an integrated flagship body.","price":2720,"factory_livery":true,"model":"res://assets/craft/fleet/codex_rs.glb","length":2.93,"triangles":8868,"pace":Vector3(1.178,1.195,1.119)},
    "parallax":{"kind":"craft","name":"Parallax","vehicle_class":"A","maker":"Vantage Aeromotive","role":"Hybrid","description":"Sculpted deep intake shoulders and a full rear haunch.","price":2800,"factory_livery":true,"model":"res://assets/craft/fleet/parallax.glb","length":2.97,"triangles":9188,"pace":Vector3(1.183,1.197,1.074)},
    "shrike_gt":{"kind":"craft","name":"Shrike GT","vehicle_class":"A","maker":"Marrow Competition","role":"Sprint","description":"Factory Shrike with enclosed propulsion and a slim tail blade.","price":2880,"factory_livery":true,"model":"res://assets/craft/fleet/shrike_gt.glb","length":2.93,"triangles":8096,"pace":Vector3(1.206,1.219,1.016)},
    "cinderline":{"kind":"craft","name":"Cinderline","vehicle_class":"A","maker":"Marrow Competition","role":"Grip","description":"Wide professional platform with active lift balance.","price":2960,"factory_livery":true,"model":"res://assets/craft/fleet/cinderline.glb","length":2.89,"triangles":7796,"pace":Vector3(1.171,1.191,1.099)},
    "pivot":{"kind":"craft","name":"Pivot","vehicle_class":"Exotic","maker":"Marrow Competition","role":"Hybrid","description":"Independent lift pods rotate during the transition to full flight.","price":3450,"factory_livery":true,"model":"res://assets/craft/fleet/pivot.glb","length":3.04,"triangles":5672,"pace":Vector3(1.225,1.232,1.082)},
    "keel_zero":{"kind":"craft","name":"Keel Zero","vehicle_class":"Exotic","maker":"Vantage Aeromotive","role":"Handling","description":"Canopy carried above a single recessed ring-shaped lift frame.","price":3630,"factory_livery":true,"model":"res://assets/craft/fleet/keel_zero.glb","length":3.0,"triangles":6448,"pace":Vector3(1.220,1.230,1.127)},
    "foundry_one":{"kind":"craft","name":"Foundry One","vehicle_class":"Exotic","maker":"FORGE","role":"Endurance","description":"Works experimental high-temperature composite chassis.","price":3990,"factory_livery":true,"model":"res://assets/craft/fleet/foundry_one.glb","length":3.04,"triangles":5992,"pace":Vector3(1.216,1.219,1.059)},
    "crosswind":{"kind":"craft","name":"Crosswind","vehicle_class":"Exotic","maker":"Kestrel Dynamics","role":"Flight","description":"Kestrel’s works Exotic with a hooked beak, split flight fins, and a louvered copper spine.","price":3990,"factory_livery":true,"model":"res://assets/craft/kestrel/Kestrel-Crosswind-R9.glb","length":3.0,"triangles":48304,"pace":Vector3(1.232,1.222,1.089),"driver_eye":Vector3(0,1.61,.32),"showroom_glass":true},
    "axiom_codex_helix":{"kind":"craft","name":"Axiom Codex Helix","vehicle_class":"Exotic","maker":"Axiom Flight Lab","role":"Hybrid","description":"Suspended jade-glass flight cell inside an open split lift ring, isolated by truss outriggers.","price":4350,"factory_livery":true,"model":"res://assets/craft/fleet/axiom_codex_helix.glb","length":3.04,"triangles":17112,"pace":Vector3(1.225,1.232,1.082)},
    "drive":{"kind":"upgrade","name":"Flux drive","description":"Each stage adds 9% top speed and 13% acceleration.","price":220},
    "stability":{"kind":"upgrade","name":"Vector stabilizers","description":"Each stage adds 7.5% steering response.","price":190},
    "factory":{"kind":"paint","name":"Factory finish","description":"Restore the current craft’s original livery.","price":0},
    "petrol":{"kind":"paint","name":"Petrol metallic","description":"Deep teal with fine metallic highlights.","price":75,"color":Color("#286e76")},
    "ivory":{"kind":"paint","name":"Ivory enamel","description":"Warm white paint for a vintage works livery.","price":95,"color":Color("#dbc7a5")},
    "orchid":{"kind":"paint","name":"Orchid pearl","description":"Deep purple with a glossy clearcoat.","price":110,"color":Color("#9b4b88")},
    "toolwall":{"kind":"decor","name":"Copper tool wall","description":"Slatted wall, drill stand and a furnished workbench.","price":125,"slot":"wall"},
    "banner":{"kind":"decor","name":"Neon Foundry sign","description":"Lit graphic panel for the workbench wall.","price":105,"slot":"wall"},
    "pad":{"kind":"decor","name":"Ion parking lights","description":"Cyan illuminated rails framing the garage display pad.","price":145,"slot":"pad"},
    "plinth":{"kind":"decor","name":"Workshop display plinth","description":"A lit trophy pedestal for the lounge corner.","price":165,"slot":"corner"},
}
const STOCK := {
    "craft":["yardbird","kite","violet","forge07","codex","dunbar_yard_tug","slipstream_d2","breakwater_d2","kestrel_k21","axiom_x4",
        "dock_runner","leadfoot","riverline","gauge","shift_boss","bolt_3","peregrine_d","trackhand","dustjack","bramble_d4","vector_club","merlin_club","rook","ironwake","verge","tangent","hyde","harrier","camber","crossbrace","saker","highline","ridgeback","osprey","dunbar_fieldhand_c3","shrike","gyrfalcon","vector_r","ashline","osprey_r","b2_terrain","stratum","nightrail","obsidian","anvil_works","crucible","codex_rs","parallax","shrike_gt","cinderline","pivot","keel_zero","foundry_one","crosswind","axiom_codex_helix"],"upgrade":["drive","stability"],"paint":["factory","petrol","ivory","orchid"],
    "decor":["toolwall","banner","pad","plinth"],"garage":["toolwall","banner","pad","plinth"],
}
