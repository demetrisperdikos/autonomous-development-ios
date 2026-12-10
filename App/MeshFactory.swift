import SceneKit

/// Procedural low-poly mesh factory. Every recognisable object is built from
/// geometry + materials + lighting (original medieval low-poly style).
enum MeshFactory {
    static let cell: CGFloat = 1.0          // world units per grid cell
    static let wallHeight: CGFloat = 2.6
    static let floorHeight: CGFloat = 3.0

    // ---------- materials ----------
    static func mat(_ color: UIColor, rough: CGFloat = 0.8, metal: CGFloat = 0, emissive: UIColor? = nil) -> SCNMaterial {
        let m = SCNMaterial()
        m.diffuse.contents = color
        m.roughness.contents = rough
        if let e = emissive { m.emission.contents = e }
        m.lightingModel = .physicallyBased
        return m
    }

    static let wood = UIColor(red: 0.45, green: 0.30, blue: 0.18, alpha: 1)
    static let woodDark = UIColor(red: 0.30, green: 0.20, blue: 0.12, alpha: 1)
    static let woodLight = UIColor(red: 0.60, green: 0.44, blue: 0.28, alpha: 1)
    static let stone = UIColor(red: 0.55, green: 0.53, blue: 0.50, alpha: 1)
    static let plaster = UIColor(red: 0.88, green: 0.82, blue: 0.70, alpha: 1)
    static let iron = UIColor(red: 0.25, green: 0.25, blue: 0.28, alpha: 1)
    static let brass = UIColor(red: 0.75, green: 0.60, blue: 0.25, alpha: 1)
    static let fabricRed = UIColor(red: 0.60, green: 0.18, blue: 0.16, alpha: 1)
    static let fabricGreen = UIColor(red: 0.25, green: 0.42, blue: 0.25, alpha: 1)
    static let candleGlow = UIColor(red: 1.0, green: 0.75, blue: 0.35, alpha: 1)

    // ---------- helpers ----------
    static func box(_ w: CGFloat, _ h: CGFloat, _ d: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let n = SCNNode(geometry: SCNBox(width: w, height: h, length: d, chamferRadius: min(w, h, d) * 0.08))
        n.geometry?.firstMaterial = m
        n.castsShadow = true
        return n
    }

    static func cyl(_ r: CGFloat, _ h: CGFloat, _ m: SCNMaterial, segments: Int = 12) -> SCNNode {
        let n = SCNNode(geometry: SCNCylinder(radius: r, height: h, radialSegmentCount: segments))
        n.geometry?.firstMaterial = m
        n.castsShadow = true
        return n
    }

    static func sphere(_ r: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let n = SCNNode(geometry: SCNSphere(radius: r))
        n.geometry?.firstMaterial = m
        n.castsShadow = true
        return n
    }

    static func cone(_ r: CGFloat, _ h: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let n = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: r, height: h))
        n.geometry?.firstMaterial = m
        n.castsShadow = true
        return n
    }

    static func group(_ nodes: SCNNode...) -> SCNNode {
        let g = SCNNode()
        for n in nodes { g.addChildNode(n) }
        return g
    }

    // ---------- furniture ----------
    static func furniture(_ kind: FurnitureKind) -> SCNNode {
        switch kind {
        case .smallTable: return smallTable()
        case .largeTable: return largeTable()
        case .bench: return bench()
        case .chair: return chair()
        case .stool: return stool()
        case .barCounter: return barCounter()
        case .aleBarrel: return barrel(UIColor(red: 0.50, green: 0.35, blue: 0.20, alpha: 1))
        case .wineBarrel: return barrel(UIColor(red: 0.40, green: 0.20, blue: 0.30, alpha: 1))
        case .beerTap: return beerTap()
        case .storageShelf: return shelf()
        case .cookingStation: return cookingStation()
        case .oven: return oven()
        case .prepTable: return prepTable()
        case .ingredientStorage: return ingredientStorage()
        case .washingStation: return washingStation()
        case .singleBed: return bed(0.9)
        case .doubleBed: return bed(1.7)
        case .wardrobe: return wardrobe()
        case .nightstand: return nightstand()
        case .candle: return candle()
        case .chandelier: return chandelier()
        case .rug: return rug()
        case .painting: return painting()
        case .plant: return plant()
        case .fireplace: return fireplace()
        case .curtain: return curtain()
        case .shield: return shield()
        case .bookshelf: return bookshelf()
        }
    }

    static func smallTable() -> SCNNode {
        let top = box(0.9, 0.08, 0.9, mat(woodLight, rough: 0.6))
        top.position.y = 0.75
        let leg = cyl(0.08, 0.72, mat(woodDark))
        leg.position.y = 0.36
        let foot = cyl(0.25, 0.06, mat(woodDark))
        foot.position.y = 0.03
        return group(top, leg, foot)
    }

    static func largeTable() -> SCNNode {
        let top = box(1.9, 0.1, 0.9, mat(woodLight, rough: 0.6))
        top.position.y = 0.78
        var legs = [SCNNode]()
        for x in [-0.8, 0.8] {
            let l = cyl(0.08, 0.74, mat(woodDark))
            l.position = SCNVector3(x, 0.37, 0)
            legs.append(l)
        }
        return group(top, legs[0], legs[1])
    }

    static func bench() -> SCNNode {
        let seat = box(1.9, 0.1, 0.4, mat(woodLight, rough: 0.6))
        seat.position.y = 0.45
        var legs = [SCNNode]()
        for x in [-0.8, 0.8] {
            let l = box(0.1, 0.4, 0.36, mat(woodDark))
            l.position = SCNVector3(x, 0.2, 0)
            legs.append(l)
        }
        return group(seat, legs[0], legs[1])
    }

    static func chair() -> SCNNode {
        let seat = box(0.45, 0.08, 0.45, mat(woodLight, rough: 0.6))
        seat.position.y = 0.45
        let back = box(0.45, 0.6, 0.08, mat(woodDark))
        back.position = SCNVector3(0, 0.75, -0.2)
        var legs = [SCNNode]()
        for x in [-0.18, 0.18] { for z in [-0.18, 0.18] {
            let l = box(0.06, 0.42, 0.06, mat(woodDark))
            l.position = SCNVector3(x, 0.21, z)
            legs.append(l)
        } }
        return group(seat, back, legs[0], legs[1], legs[2], legs[3])
    }

    static func stool() -> SCNNode {
        let seat = cyl(0.22, 0.08, mat(woodLight, rough: 0.6))
        seat.position.y = 0.45
        let leg = cyl(0.07, 0.42, mat(woodDark))
        leg.position.y = 0.21
        return group(seat, leg)
    }

    static func barCounter() -> SCNNode {
        let body = box(1.9, 1.0, 0.6, mat(woodDark, rough: 0.7))
        body.position.y = 0.5
        let top = box(2.0, 0.08, 0.75, mat(woodLight, rough: 0.5))
        top.position.y = 1.04
        let trim = box(1.9, 0.12, 0.62, mat(brass, rough: 0.4, metal: 0.6))
        trim.position.y = 0.9
        return group(body, top, trim)
    }

    static func barrel(_ color: UIColor) -> SCNNode {
        let body = cyl(0.32, 0.8, mat(color, rough: 0.75), 14)
        body.position.y = 0.4
        let hoop1 = SCNNode(geometry: SCNTorus(ringRadius: 0.33, pipeRadius: 0.03, radialSegmentCount: 16))
        hoop1.geometry?.firstMaterial = mat(iron, rough: 0.4, metal: 0.7)
        hoop1.position.y = 0.6
        let hoop2 = SCNNode(geometry: SCNTorus(ringRadius: 0.33, pipeRadius: 0.03, radialSegmentCount: 16))
        hoop2.geometry?.firstMaterial = mat(iron, rough: 0.4, metal: 0.7)
        hoop2.position.y = 0.2
        return group(body, hoop1, hoop2)
    }

    static func beerTap() -> SCNNode {
        let post = box(0.3, 1.2, 0.3, mat(woodDark))
        post.position.y = 0.6
        let tap = cyl(0.05, 0.3, mat(brass, rough: 0.3, metal: 0.8))
        tap.position = SCNVector3(0, 1.0, 0.25)
        tap.rotation = SCNVector4(1, 0, 0, Double.pi / 2)
        let handle = box(0.06, 0.25, 0.06, mat(fabricRed))
        handle.position = SCNVector3(0, 1.15, 0.3)
        return group(post, tap, handle)
    }

    static func shelf() -> SCNNode {
        let frame = box(1.9, 1.6, 0.4, mat(woodDark))
        frame.position.y = 0.8
        var items = [SCNNode]()
        for i in 0..<3 {
            let y = 0.45 + Double(i) * 0.5
            let plank = box(1.8, 0.06, 0.36, mat(woodLight, rough: 0.6))
            plank.position = SCNVector3(0, y, 0)
            items.append(plank)
            let pot = cyl(0.1, 0.18, mat(i == 1 ? fabricGreen : UIColor(red: 0.7, green: 0.55, blue: 0.3, alpha: 1)))
            pot.position = SCNVector3(-0.5 + Double(i) * 0.5, y + 0.12, 0)
            items.append(pot)
        }
        return group(frame, items[0], items[1], items[2], items[3], items[4], items[5])
    }

    static func cookingStation() -> SCNNode {
        let body = box(1.9, 0.9, 0.6, mat(stone, rough: 0.9))
        body.position.y = 0.45
        let top = box(1.9, 0.06, 0.65, mat(iron, rough: 0.5, metal: 0.5))
        top.position.y = 0.93
        let pot = cyl(0.18, 0.2, mat(iron, rough: 0.4, metal: 0.6))
        pot.position = SCNVector3(-0.4, 1.05, 0)
        let fire = sphere(0.12, mat(UIColor(red: 1.0, green: 0.5, blue: 0.1, alpha: 1), emissive: UIColor(red: 1.0, green: 0.45, blue: 0.1, alpha: 1)))
        fire.position = SCNVector3(0.4, 0.95, 0)
        fire.name = "fire"
        return group(body, top, pot, fire)
    }

    static func oven() -> SCNNode {
        let body = box(0.8, 1.1, 0.8, mat(stone, rough: 0.9))
        body.position.y = 0.55
        let door = box(0.5, 0.4, 0.06, mat(iron, rough: 0.5, metal: 0.5))
        door.position = SCNVector3(0, 0.5, 0.42)
        let glow = box(0.4, 0.3, 0.02, mat(UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 1), emissive: UIColor(red: 1.0, green: 0.4, blue: 0.05, alpha: 1)))
        glow.position = SCNVector3(0, 0.5, 0.44)
        glow.name = "glow"
        let chimney = box(0.3, 0.8, 0.3, mat(stone))
        chimney.position = SCNVector3(0, 1.5, 0)
        return group(body, door, glow, chimney)
    }

    static func prepTable() -> SCNNode {
        let top = box(1.9, 0.08, 0.7, mat(woodLight, rough: 0.6))
        top.position.y = 0.85
        var legs = [SCNNode]()
        for x in [-0.8, 0.8] {
            let l = box(0.1, 0.82, 0.6, mat(woodDark))
            l.position = SCNVector3(x, 0.41, 0)
            legs.append(l)
        }
        let board = box(0.5, 0.04, 0.35, mat(woodLight, rough: 0.5))
        board.position = SCNVector3(0.3, 0.91, 0)
        return group(top, legs[0], legs[1], board)
    }

    static func ingredientStorage() -> SCNNode {
        let crate = box(0.8, 0.7, 0.8, mat(woodLight, rough: 0.8))
        crate.position.y = 0.35
        let veg = sphere(0.12, mat(fabricGreen))
        veg.position = SCNVector3(0.15, 0.78, 0.1)
        let veg2 = sphere(0.1, mat(UIColor(red: 0.8, green: 0.3, blue: 0.2, alpha: 1)))
        veg2.position = SCNVector3(-0.15, 0.76, -0.1)
        return group(crate, veg, veg2)
    }

    static func washingStation() -> SCNNode {
        let basin = box(0.8, 0.6, 0.6, mat(stone, rough: 0.8))
        basin.position.y = 0.3
        let water = box(0.7, 0.04, 0.5, mat(UIColor(red: 0.3, green: 0.5, blue: 0.7, alpha: 1), rough: 0.1))
        water.position.y = 0.58
        let tap = cyl(0.04, 0.3, mat(brass, rough: 0.3, metal: 0.8))
        tap.position = SCNVector3(0, 0.75, -0.2)
        return group(basin, water, tap)
    }

    static func bed(_ width: CGFloat) -> SCNNode {
        let frame = box(width, 0.35, 1.9, mat(woodDark))
        frame.position.y = 0.18
        let mattress = box(width - 0.1, 0.15, 1.8, mat(plaster, rough: 0.9))
        mattress.position.y = 0.42
        let blanket = box(width - 0.1, 0.1, 1.2, mat(fabricRed, rough: 0.9))
        blanket.position = SCNVector3(0, 0.5, 0.3)
        let pillow = box(width * 0.6, 0.12, 0.4, mat(UIColor(white: 0.92, alpha: 1), rough: 0.9))
        pillow.position = SCNVector3(0, 0.52, -0.7)
        let head = box(width, 0.8, 0.1, mat(woodDark))
        head.position = SCNVector3(0, 0.4, -0.95)
        return group(frame, mattress, blanket, pillow, head)
    }

    static func wardrobe() -> SCNNode {
        let body = box(0.8, 1.8, 0.6, mat(woodDark, rough: 0.7))
        body.position.y = 0.9
        let door1 = box(0.36, 1.6, 0.04, mat(woodLight, rough: 0.6))
        door1.position = SCNVector3(-0.2, 0.9, 0.32)
        let door2 = box(0.36, 1.6, 0.04, mat(woodLight, rough: 0.6))
        door2.position = SCNVector3(0.2, 0.9, 0.32)
        let knob = sphere(0.04, mat(brass, rough: 0.3, metal: 0.8))
        knob.position = SCNVector3(0, 0.9, 0.36)
        return group(body, door1, door2, knob)
    }

    static func nightstand() -> SCNNode {
        let body = box(0.5, 0.6, 0.5, mat(woodDark))
        body.position.y = 0.3
        let top = box(0.55, 0.05, 0.55, mat(woodLight, rough: 0.6))
        top.position.y = 0.62
        let candle = candle()
        candle.position.y = 0.65
        candle.scale = SCNVector3(0.6, 0.6, 0.6)
        return group(body, top, candle)
    }

    static func candle() -> SCNNode {
        let holder = cyl(0.1, 0.05, mat(brass, rough: 0.4, metal: 0.7))
        holder.position.y = 0.9
        let stick = cyl(0.05, 0.12, mat(plaster))
        stick.position.y = 0.98
        let flame = sphere(0.05, mat(candleGlow, emissive: UIColor(red: 1.0, green: 0.7, blue: 0.25, alpha: 1)))
        flame.position.y = 1.1
        flame.name = "flame"
        let pole = cyl(0.03, 0.9, mat(iron, rough: 0.5, metal: 0.5))
        pole.position.y = 0.45
        return group(holder, stick, flame, pole)
    }

    static func chandelier() -> SCNNode {
        let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.45, pipeRadius: 0.05))
        ring.geometry?.firstMaterial = mat(brass, rough: 0.35, metal: 0.8)
        ring.position.y = 2.2
        var candles = [SCNNode]()
        for i in 0..<6 {
            let a = Double(i) / 6.0 * Double.pi * 2
            let c = sphere(0.06, mat(candleGlow, emissive: UIColor(red: 1.0, green: 0.7, blue: 0.25, alpha: 1)))
            c.position = SCNVector3(CGFloat(cos(a)) * 0.45, 2.32, CGFloat(sin(a)) * 0.45)
            c.name = "flame"
            candles.append(c)
        }
        let chain = cyl(0.02, 0.5, mat(iron, rough: 0.5, metal: 0.5))
        chain.position.y = 2.6
        return group(ring, chain, candles[0], candles[1], candles[2], candles[3], candles[4], candles[5])
    }

    static func rug() -> SCNNode {
        let r = box(1.9, 0.03, 1.9, mat(fabricRed, rough: 0.95))
        r.position.y = 0.015
        let inner = box(1.4, 0.032, 1.4, mat(UIColor(red: 0.75, green: 0.55, blue: 0.25, alpha: 1), rough: 0.95))
        inner.position.y = 0.02
        r.castsShadow = false
        return group(r, inner)
    }

    static func painting() -> SCNNode {
        let frame = box(0.7, 0.55, 0.05, mat(woodDark))
        frame.position.y = 1.6
        let canvas = box(0.6, 0.45, 0.02, mat(UIColor(red: 0.35, green: 0.45, blue: 0.35, alpha: 1)))
        canvas.position = SCNVector3(0, 1.6, 0.04)
        return group(frame, canvas)
    }

    static func plant() -> SCNNode {
        let pot = cyl(0.18, 0.25, mat(UIColor(red: 0.6, green: 0.35, blue: 0.25, alpha: 1)))
        pot.position.y = 0.12
        let leaves = sphere(0.3, mat(fabricGreen))
        leaves.position.y = 0.55
        leaves.scale = SCNVector3(1, 1.3, 1)
        return group(pot, leaves)
    }

    static func fireplace() -> SCNNode {
        let body = box(1.9, 1.6, 0.7, mat(stone, rough: 0.9))
        body.position.y = 0.8
        let opening = box(1.1, 0.8, 0.1, mat(woodDark))
        opening.position = SCNVector3(0, 0.5, 0.36)
        let fire = sphere(0.25, mat(UIColor(red: 1.0, green: 0.5, blue: 0.1, alpha: 1), emissive: UIColor(red: 1.0, green: 0.4, blue: 0.05, alpha: 1)))
        fire.position = SCNVector3(0, 0.45, 0.3)
        fire.scale = SCNVector3(1.4, 1.0, 0.6)
        fire.name = "fire"
        let mantel = box(2.0, 0.12, 0.8, mat(woodDark))
        mantel.position.y = 1.65
        let chimney = box(1.2, 0.9, 0.5, mat(stone))
        chimney.position.y = 2.1
        return group(body, opening, fire, mantel, chimney)
    }

    static func curtain() -> SCNNode {
        let rod = cyl(0.03, 0.8, mat(brass, rough: 0.3, metal: 0.8))
        rod.position = SCNVector3(0, 1.9, 0.05)
        rod.rotation = SCNVector4(0, 0, 1, Double.pi / 2)
        let cloth = box(0.7, 1.2, 0.06, mat(fabricGreen, rough: 0.95))
        cloth.position = SCNVector3(0, 1.3, 0.06)
        return group(rod, cloth)
    }

    static func shield() -> SCNNode {
        let face = cyl(0.3, 0.06, mat(iron, rough: 0.4, metal: 0.7), 8)
        face.position = SCNVector3(0, 1.6, 0.05)
        face.rotation = SCNVector4(1, 0, 0, Double.pi / 2)
        let boss = sphere(0.08, mat(brass, rough: 0.3, metal: 0.8))
        boss.position = SCNVector3(0, 1.6, 0.1)
        return group(face, boss)
    }

    static func bookshelf() -> SCNNode {
        let frame = box(0.9, 1.8, 0.4, mat(woodDark))
        frame.position.y = 0.9
        var books = [SCNNode]()
        let colors = [fabricRed, fabricGreen, UIColor(red: 0.3, green: 0.35, blue: 0.6, alpha: 1), UIColor(red: 0.7, green: 0.6, blue: 0.2, alpha: 1)]
        for row in 0..<3 {
            for i in 0..<4 {
                let b = box(0.14, 0.35, 0.25, mat(colors[(row + i) % 4], rough: 0.9))
                b.position = SCNVector3(-0.3 + Double(i) * 0.2, 0.45 + Double(row) * 0.55, 0.05)
                books.append(b)
            }
        }
        return group(frame, books[0], books[1], books[2], books[3], books[4], books[5], books[6], books[7], books[8], books[9], books[10], books[11])
    }

    // ---------- characters ----------
    static let skinTones = [
        UIColor(red: 0.85, green: 0.65, blue: 0.5, alpha: 1),
        UIColor(red: 0.7, green: 0.5, blue: 0.38, alpha: 1),
        UIColor(red: 0.55, green: 0.4, blue: 0.3, alpha: 1),
        UIColor(red: 0.9, green: 0.75, blue: 0.6, alpha: 1),
    ]
    static let clothColors = [
        UIColor(red: 0.5, green: 0.3, blue: 0.2, alpha: 1),
        UIColor(red: 0.3, green: 0.45, blue: 0.55, alpha: 1),
        UIColor(red: 0.55, green: 0.2, blue: 0.2, alpha: 1),
        UIColor(red: 0.35, green: 0.5, blue: 0.3, alpha: 1),
        UIColor(red: 0.6, green: 0.55, blue: 0.3, alpha: 1),
        UIColor(red: 0.45, green: 0.35, blue: 0.55, alpha: 1),
    ]

    /// A person: body, head, clothing, hair/hat, arms, legs. Returns node with
    /// children named "legL", "legR", "armL", "armR" for walk animation.
    static func person(_ variant: Int, _ role: String) -> SCNNode {
        let skin = skinTones[variant % skinTones.count]
        let cloth = clothColors[variant % clothColors.count]
        let g = SCNNode()

        let body = box(0.42, 0.55, 0.28, mat(cloth, rough: 0.9))
        body.position.y = 0.85
        g.addChildNode(body)

        let head = sphere(0.17, mat(skin, rough: 0.8))
        head.position.y = 1.32
        g.addChildNode(head)

        // hair or hat
        if role == "bartender" || role == "waitress" {
            let cap = cone(0.2, 0.18, mat(woodDark))
            cap.position.y = 1.5
            g.addChildNode(cap)
        } else {
            let hair = sphere(0.18, mat(UIColor(red: 0.25, green: 0.18, blue: 0.12, alpha: 1)))
            hair.position.y = 1.42
            hair.scale = SCNVector3(1, 0.7, 1)
            g.addChildNode(hair)
        }

        // apron for staff
        if role != "customer" {
            let apron = box(0.36, 0.4, 0.04, mat(plaster, rough: 0.9))
            apron.position = SCNVector3(0, 0.8, 0.16)
            g.addChildNode(apron)
        }

        let armL = box(0.1, 0.45, 0.1, mat(cloth, rough: 0.9))
        armL.position = SCNVector3(-0.28, 0.85, 0)
        armL.name = "armL"
        let armR = box(0.1, 0.45, 0.1, mat(cloth, rough: 0.9))
        armR.position = SCNVector3(0.28, 0.85, 0)
        armR.name = "armR"
        g.addChildNode(armL); g.addChildNode(armR)

        let legL = box(0.12, 0.5, 0.12, mat(woodDark, rough: 0.9))
        legL.position = SCNVector3(-0.11, 0.28, 0)
        legL.name = "legL"
        let legR = box(0.12, 0.5, 0.12, mat(woodDark, rough: 0.9))
        legR.position = SCNVector3(0.11, 0.28, 0)
        legR.name = "legR"
        g.addChildNode(legL); g.addChildNode(legR)

        return g
    }
}
