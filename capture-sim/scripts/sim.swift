// unity-sim-verify — Unity Editor window control (macOS).
// Copyright 2026 Ameen Yarkhan. Licensed under the Apache License, Version 2.0.
// See LICENSE and NOTICE at the repository root.
// Subcommands: winid | bounds | activate | tap <fracX> <fracY> [--single]
// Window capture itself is done by the bash wrapper (screencapture). This handles
// window lookup, app activation, and real synthetic clicks. Resolution-independent
// (fractions), so retina scaling is irrelevant.
import CoreGraphics
import Foundation
import AppKit

struct Win { let id: Int; let x, y, w, h: Double; let pid: Int }

func unityWindow() -> Win? {
    guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return nil }
    for win in list {
        let owner = win[kCGWindowOwnerName as String] as? String ?? ""
        let name  = win[kCGWindowName as String] as? String ?? ""
        // Main editor window: owner "Unity" with a real title like "Scene - Project - ...".
        if owner == "Unity" && name.contains(" - ") {
            guard let b = win[kCGWindowBounds as String] as? [String: Any] else { continue }
            return Win(id: win[kCGWindowNumber as String] as? Int ?? -1,
                       x: b["X"] as? Double ?? 0, y: b["Y"] as? Double ?? 0,
                       w: b["Width"] as? Double ?? 0, h: b["Height"] as? Double ?? 0,
                       pid: win[kCGWindowOwnerPID as String] as? Int ?? 0)
        }
    }
    return nil
}

func isFront(_ pid: Int) -> Bool { NSWorkspace.shared.frontmostApplication?.processIdentifier == pid_t(pid) }
func activate(_ pid: Int) { if let app = NSRunningApplication(processIdentifier: pid_t(pid)) { app.activate(); usleep(400_000) } }
func click(_ x: Double, _ y: Double) {
    let pt = CGPoint(x: x, y: y)
    CGEvent(mouseEventSource: nil, mouseType: .mouseMoved,    mouseCursorPosition: pt, mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(40_000)
    CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: pt, mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(60_000) // brief hold, like a real tap
    CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp,   mouseCursorPosition: pt, mouseButton: .left)?.post(tap: .cghidEventTap)
}

let a = CommandLine.arguments
let cmd = a.count > 1 ? a[1] : ""
guard let win = unityWindow() else { FileHandle.standardError.write("ERR: Unity editor window not found\n".data(using: .utf8)!); exit(3) }

switch cmd {
case "winid":   print(win.id)
case "bounds":  print("\(Int(win.x)) \(Int(win.y)) \(Int(win.w)) \(Int(win.h))")
case "activate": activate(win.pid); print("activated")
case "tap":
    guard a.count >= 4, let fx = Double(a[2]), let fy = Double(a[3]) else { print("usage: tap <fracX> <fracY> [--single]"); exit(2) }
    let single = a.contains("--single")
    let wasFront = isFront(win.pid)
    activate(win.pid)
    let sx = win.x + fx*win.w, sy = win.y + fy*win.h
    // When Unity is brought forward, the editor swallows the first Game-view click
    // (it just focuses the panel). Send a focus-click first, only in that case.
    if !wasFront && !single { click(sx, sy); usleep(250_000) }
    click(sx, sy)
    print("tapped frac=(\(fx),\(fy)) screen=(\(Int(sx)),\(Int(sy))) focusClick=\(!wasFront && !single)")
default:
    print("usage: sim.swift winid|bounds|activate|tap <fracX> <fracY> [--single]"); exit(2)
}
