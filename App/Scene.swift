import SceneKit
import SwiftUI

/// SceneKit view: isometric orthographic camera, gestures, day/night, wall hiding.
struct TavernSceneView: View {
    @ObservedObject var game: Game
    @State private var sceneVM = SceneVM()

    var body: some View {
        SceneContainer(game: game, vm: sceneVM)
    }
}

struct SceneContainer: View {
    @ObservedObject var game: Game
    @ObservedObject var vm: SceneVM

    var body: some View {
        SceneUIView(game: game, vm: vm)
    }
}

/// UIKit SCNView wrapped in SwiftUI so pan/pinch/rotate gestures work.
struct SceneUIView: UIViewRepresentable {
    let game: Game
    let vm: SceneVM

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView()
        v.scene = vm.scene
        v.allowsCameraControl = false
        v.antialiasingMode = .multisampling4X
        v.autoenablesDefaultLighting = false
        v.backgroundColor = UIColor(red: 0.08, green: 0.09, blue: 0.14, alpha: 1)
        v.isOpaque = true

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pan(_:)))
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pinch(_:)))
        let rotate = UIRotationGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.rotate(_:)))
        pan.maximumNumberOfTouches = 1
        pinch.maximumNumberOfTouches = 2
        rotate.maximumNumberOfTouches = 2
        v.addGestureRecognizer(pan)
        v.addGestureRecognizer(pinch)
        v.addGestureRecognizer(rotate)

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap(_:)))
        tap.numberOfTapsRequired = 1
        v.addGestureRecognizer(tap)
        tap.require(toFail: pan)

        vm.attach(game, view: v)
        return v
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(vm: vm) }

    final class Coordinator: NSObject {
        let vm: SceneVM
        init(vm: SceneVM) { self.vm = vm }

        @objc func pan(_ g: UIPanGestureRecognizer) {
            guard let v = g.view as? SCNView else { return }
            let t = g.translation(in: v)
            vm.panBy(dx: Double(t.x) * 0.01 / vm.zoom, dy: -Double(t.y) * 0.01 / vm.zoom)
            g.setTranslation(.zero, in: v)
        }

        @objc func pinch(_ g: UIPinchGestureRecognizer) {
            vm.setZoom(vm.zoom * Double(g.scale))
            g.scale = 1.0
        }

        @objc func rotate(_ g: UIRotationGestureRecognizer) {
            vm.rotateBy(Double(g.rotation))
            g.rotation = 0
        }

        @objc func tap(_ g: UITapGestureRecognizer) {
            guard let v = g.view as? SCNView, let game = vm.game else { return }
            let p = g.location(in: v)
            let hits = v.hitTest(p, nil)
            guard let hit = hits.first else { return }
            let node = hit.node
            var cur: SCNNode? = node
            while let c = cur {
                if let name = c.name, name.hasPrefix("furn_") {
                    let idStr = name.dropFirst(5)
                    if let uuid = UUID(uuidString: idStr), let f = game.furniture.first(where: { $0.id == uuid }) {
                        game.selected = f
                        return
                    }
                }
                cur = c.parent
            }
            game.selected = nil
        }
    }
}

final class SceneVM: ObservableObject {
    let scene = SCNScene()
    var cameraNode = SCNNode()
    weak var game: Game?

    private var floorNodes = [SCNNode]()
    private var furnitureNodes = [UUID: SCNNode]()
    private var customerNodes = [UUID: SCNNode]()
    private var staffNodes = [UUID: SCNNode]()
    private var wallNodes = [SCNNode]()
    private var sunLight: SCNNode?
    private var ambientLight: SCNNode?

    var yaw: CGFloat = Double.pi / 4          // isometric 45°
    var pitch: CGFloat = 0.6            // ~34°
    var zoom: CGFloat = 1.0             // orthographic scale
    var panOffset = CGPoint.zero

    var panGesture: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { v in
                self.panOffset.x += Double(v.translation.width) * 0.01 / zoom
                self.panOffset.y -= Double(v.translation.height) * 0.01 / zoom
                self.self.updateCamera()
            }
    }

    var zoomGesture: some Gesture {
        MagnificationGesture()
            .onChanged { v in
                self.zoom = max(0.5, min(3.0, self.zoom * Double(v)))
                self.self.updateCamera()
            }
    }

    func attach(_ game: Game) {
        self.game = game
        buildScene()
        game.sceneTick = { [weak self] in self?.tick() }
    }

    // ---------- scene construction ----------
    func buildScene() {
        scene.background.contents = UIColor(red: 0.08, green: 0.09, blue: 0.14, alpha: 1)

        let cam = SCNNode()
        cam.camera = SCNCamera()
        cam.camera?.usesOrthographicProjection = true
        cam.camera?.fieldOfView = 30
        cameraNode = cam
        scene.rootNode.addChildNode(cam)
        self.self.updateCamera()

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 900
        sun.light?.color = UIColor(red: 1.0, green: 0.9, blue: 0.75, alpha: 1)
        sun.light?.castsShadow = true
        sunLight = sun
        scene.rootNode.addChildNode(sun)

        let amb = SCNNode()
        amb.light = SCNLight()
        amb.light?.type = .ambient
        amb.light?.intensity = 300
        amb.light?.color = UIColor(red: 0.5, green: 0.55, blue: 0.7, alpha: 1)
        ambientLight = amb
        scene.rootNode.addChildNode(amb)

        rebuildFloors()
        rebuildFurniture()
        rebuildPeople()
    }

    func rebuildFloors() {
        guard let game = game else { return }
        floorNodes.forEach { $0.removeFromParentNode() }
        floorNodes = []
        wallNodes = []
        for (i, f) in game.floors.enumerated() where f.built {
            let node = buildFloorNode(f, i)
            scene.rootNode.addChildNode(node)
            floorNodes.append(node)
        }
    }

    func buildFloorNode(_ f: TavernFloor, _ index: Int) -> SCNNode {
        let g = SCNNode()
        let y = CGFloat(index) * MeshFactory.floorHeight

        // floor slab
        let floorMat = MeshFactory.mat(floorColor(f.floorMaterial), rough: 0.9)
        let slab = MeshFactory.box(CGFloat(f.width) * MeshFactory.cell, 0.15, CGFloat(f.depth) * MeshFactory.cell, floorMat)
        slab.position = SCNVector3(CGFloat(f.width) * 0.5, y - 0.075, CGFloat(f.depth) * 0.5)
        slab.castsShadow = false
        g.addChildNode(slab)

        // walls
        for gy in 0..<f.depth {
            for gx in 0..<f.width {
                let kind = f.walls[gy][gx].kind
                if kind == 0 {
                    let wall = MeshFactory.box(MeshFactory.cell, MeshFactory.wallHeight, MeshFactory.cell, MeshFactory.mat(wallColor(f.wallMaterial), rough: 0.9))
                    wall.position = SCNVector3(CGFloat(gx) + 0.5, y + MeshFactory.wallHeight / 2, CGFloat(gy) + 0.5)
                    wall.name = "wall"
                    g.addChildNode(wall)
                    wallNodes.append(wall)
                } else if kind == 1 {
                    // door: two posts + lintel
                    let post1 = MeshFactory.box(0.15, MeshFactory.wallHeight, MeshFactory.cell, MeshFactory.mat(MeshFactory.woodDark))
                    post1.position = SCNVector3(CGFloat(gx) + 0.1, y + MeshFactory.wallHeight / 2, CGFloat(gy) + 0.5)
                    let post2 = MeshFactory.box(0.15, MeshFactory.wallHeight, MeshFactory.cell, MeshFactory.mat(MeshFactory.woodDark))
                    post2.position = SCNVector3(CGFloat(gx) + 0.9, y + MeshFactory.wallHeight / 2, CGFloat(gy) + 0.5)
                    let lintel = MeshFactory.box(MeshFactory.cell, 0.5, MeshFactory.cell, MeshFactory.mat(MeshFactory.woodDark))
                    lintel.position = SCNVector3(CGFloat(gx) + 0.5, y + MeshFactory.wallHeight - 0.25, CGFloat(gy) + 0.5)
                    g.addChildNode(post1); g.addChildNode(post2); g.addChildNode(lintel)
                } else if kind == 2 {
                    // window: sill + glass
                    let sill = MeshFactory.box(MeshFactory.cell, 0.9, MeshFactory.cell, MeshFactory.mat(MeshFactory.stone))
                    sill.position = SCNVector3(CGFloat(gx) + 0.5, y + 0.45, CGFloat(gy) + 0.5)
                    let glass = MeshFactory.box(MeshFactory.cell * 0.8, 1.0, 0.05, MeshFactory.mat(UIColor(red: 0.6, green: 0.75, blue: 0.9, alpha: 1), rough: 0.1, metal: 0.2))
                    glass.position = SCNVector3(CGFloat(gx) + 0.5, y + 1.6, CGFloat(gy) + 0.5)
                    g.addChildNode(sill); g.addChildNode(glass)
                }
            }
        }

        // stairs
        for s in game.stairs where s.floor == index {
            let stairNode = buildStairs()
            stairNode.position = SCNVector3(CGFloat(s.gx) + 0.5, y, CGFloat(s.gy) + 0.5)
            g.addChildNode(stairNode)
        }
        return g
    }

    func buildStairs() -> SCNNode {
        let g = SCNNode()
        for i in 0..<6 {
            let step = MeshFactory.box(0.9, 0.12, 0.35, MeshFactory.mat(MeshFactory.woodLight))
            step.position = SCNVector3(0, CGFloat(i) * 0.5 + 0.06, CGFloat(i) * 0.35 - 0.9)
            g.addChildNode(step)
        }
        return g
    }

    func floorColor(_ m: Int) -> UIColor {
        switch m {
        case 1: return MeshFactory.stone
        case 2: return UIColor(red: 0.7, green: 0.68, blue: 0.62)
        default: return MeshFactory.woodLight
        }
    }

    func wallColor(_ m: Int) -> UIColor {
        switch m {
        case 1: return MeshFactory.plaster
        case 2: return MeshFactory.wood
        default: return MeshFactory.stone
        }
    }

    func rebuildFurniture() {
        guard let game = game else { return }
        furnitureNodes.forEach { $0.removeFromParentNode() }
        furnitureNodes = []
        for f in game.furniture {
            let node = MeshFactory.furniture(f.kind)
            let (w, h) = f.kind.size
            node.position = SCNVector3(CGFloat(f.gx) + CGFloat(w) * 0.5, CGFloat(f.floor) * MeshFactory.floorHeight, CGFloat(f.gy) + CGFloat(h) * 0.5)
            node.rotation = SCNVector4(0, 1, 0, CGFloat(f.rot) * Double.pi / 2)
            node.name = "furniture"
            scene.rootNode.addChildNode(node)
            furnitureNodes[f.id] = node
        }
    }

    func rebuildPeople() {
        guard let game = game else { return }
        customerNodes.forEach { $0.removeFromParentNode() }
        customerNodes = []
        staffNodes.forEach { $0.removeFromParentNode() }
        staffNodes = []
        for c in game.customers {
            let node = MeshFactory.person(c.appearance, "customer")
            node.name = "customer"
            scene.rootNode.addChildNode(node)
            customerNodes[c.id] = node
            c.node = node
        }
        for s in game.staff {
            let node = MeshFactory.person(0, s.role)
            node.name = "staff"
            scene.rootNode.addChildNode(node)
            staffNodes[s.id] = node
        }
    }

    // ---------- per-frame ----------
    func tick() {
        guard let game = game else { return }
        let t = game.minutes
        // day/night lighting
        let dayFactor = max(0.0, min(1.0, Double(t) / 720.0))   // 0 at midnight, 1 at noon
        sunLight?.light?.intensity = CGFloat(300 + 600 * dayFactor)
        ambientLight?.light?.intensity = CGFloat(150 + 150 * dayFactor)
        scene.background.contents = UIColor(red: 0.08 + 0.3 * CGFloat(dayFactor), green: 0.09 + 0.3 * CGFloat(dayFactor), blue: 0.14 + 0.3 * CGFloat(dayFactor))

        // move people
        for c in game.customers {
            guard let node = c.node else { continue }
            node.position = SCNVector3(Double(c.pos.x), Double(c.floor) * Double(MeshFactory.floorHeight), Double(c.pos.z))
            node.rotation = SCNVector4(0, 1, 0, Float(c.heading))
            animateWalk(node, moving: c.state == .walkingToSeat || c.state == .entering || c.state == .leaving)
        }
        // staff positions (simple: stand near bar / tables)
        var i = 0
        for s in game.staff {
            guard let node = staffNodes[s.id] else { continue }
            let bar = game.furniture.first { $0.kind == .barCounter }
            if s.role == "bartender" {
                let p = bar != nil ? SCNVector3(Double(bar!.gx) + 1.0, 0, Double(bar!.gy) - 0.5) : SCNVector3(2, 0, 2)
                node.position = p
            } else {
                let tables = game.furniture.filter { $0.kind == .smallTable || $0.kind == .largeTable }
                if let t = tables.first(where: { $0.id == game.customers.first?.seat?.id }) ?? tables.first {
                    node.position = SCNVector3(Double(t!.gx) + 0.5, 0, Double(t!.gy) - 0.5)
                } else {
                    node.position = SCNVector3(Double(i) * 1.5 + 1, 0, 4)
                }
            }
            i += 1
        }

        // hide walls facing camera
        hideWalls()
    }

    func hideWalls() {
        // hide walls whose normal points toward the camera (simple: hide south & east walls when yaw ~45°)
        let hideSouth = yaw > 0 && yaw < Double.pi
        let hideEast = yaw > Double.pi / 2 && yaw < Double.pi
        for w in wallNodes {
            let p = w.position
            let isSouth = p.z < 1.0
            let isEast = p.x > 10.0
            w.isHidden = (hideSouth && isSouth) || (hideEast && isEast)
        }
    }

    func animateWalk(_ node: SCNNode, moving: Bool) {
        let phase = CGFloat(scene.rootNode.childNodes.count) * 0.1
        if let legL = node.childNode(withName: "legL", recursively: false) {
            legL.rotation = moving ? SCNVector4(1, 0, 0, Float(sin(Double(phase) * 6) * 0.5)) : SCNVector4(1, 0, 0, 0)
        }
        if let legR = node.childNode(withName: "legR", recursively: false) {
            legR.rotation = moving ? SCNVector4(1, 0, 0, Float(sin(Double(phase) * 6 + Double.pi) * 0.5)) : SCNVector4(1, 0, 0, 0)
        }
    }

    func updateCamera() {
        let dist: CGFloat = 30
        let x = panOffset.x + dist * cos(yaw) * cos(pitch)
        let z = panOffset.y + dist * sin(yaw) * cos(pitch)
        let y = dist * sin(pitch) + 4
        cameraNode.position = SCNVector3(x, y, z)
        cameraNode.look(at: SCNVector3(panOffset.x, 2, panOffset.y))
        cameraNode.camera?.usesOrthographicProjection = true
        cameraNode.camera?.fieldOfView = 30 / zoom
    }
}