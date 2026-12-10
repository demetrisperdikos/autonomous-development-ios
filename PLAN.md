# Autonomous Development — Medieval Tavern Simulator (Tavern Master fidelity)

## WHAT THIS REQUIRES (every line delivered)
1. Isometric view → orthographic camera, fixed 30° pitch, yaw rotatable in 90° steps (Tavern Master style).
2. 3D world → SceneKit (native Apple framework, no third-party libs), real 3D meshes, shadows, lights.
3. Core loop → open tavern → customers enter → seat → order → staff prepare/deliver → consume → pay → restock → pay staff → daily review → reinvest.
4. Customers entering/ordering/eating/paying/leaving → full state machine per customer.
5. Staff management → bartender (bar orders) + waitress (table orders), hire more, pay daily wages.
6. Day/night cycle → 1 real second = 1 game minute, day 06:00–22:00 open, night closes, daily financial report, reinvest.
7. Cozy medieval atmosphere → warm wood/stone, timber framing, flickering candles, fireplaces, barrels, lanterns, rugs, day/night lighting.
8. Native iOS app → Swift + SwiftUI + SceneKit, iOS 17, landscape.
9. Landscape → UIInterfaceOrientationLandscapeLeft/Right.
10. Fully interactive 3D isometric environment → pan/pinch/rotate/tap, build mode, furniture move/rotate/sell.
11. Offline single-player → no network, no APIs.
12. Persistent local save → JSON save/load in UserDefaults, autosave.

## Technology
SceneKit (native). All recognisable objects are procedurally generated low-poly meshes built in code
(geometry + materials + lighting) — the request explicitly allows this when external assets are unavailable.
Characters: body, head, clothing, hair/hat, arms, legs with walk animation. Furniture: tables, benches,
chairs, stools, bar counters, barrels, taps, shelves, stoves, ovens, prep tables, storage, washing
station, beds, wardrobes, nightstands, candles, chandeliers, rugs, paintings, plants, fireplaces,
curtains, shields, bookshelves (30+ distinct objects).

## Files (App/)
- App.swift — entry, landscape, ContentView
- GameState.swift — gold, day, clock, supplies, staff, research, save/load (Codable JSON)
- Tavern.swift — grid model: floors, walls, doors, windows, stairs, furniture, reachability
- Models.swift — procedural mesh factory (furniture, characters, walls, floor, props)
- Scene.swift — SceneKit scene, camera, lights, day/night, wall hiding, animation
- Simulation.swift — customers, staff, orders, money, day cycle
- UI: HUD.swift, BuildMenu.swift, ReportSheet.swift, StaffSheet.swift, CameraGestures.swift
- wiki/<feature>.md notes

## Proof
ios_build compiles on a real Mac → TestFlight; preview workflow records simulator screenshots.
