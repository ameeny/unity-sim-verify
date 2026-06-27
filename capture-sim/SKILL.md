---
name: capture-sim
description: Visually verify Unity changes on macOS by screenshotting the Game / Device-Simulator view and clicking through the UI with real OS taps — without the Unity-MCP calls that crash the Editor. Use after any UI/scene/gameplay change to SEE and INTERACT with the running game instead of asking the user for screenshots. macOS only.
---

# capture-sim — see & drive the Unity Simulator (macOS)

Visually confirm Unity changes by capturing the Editor's **Game / Device
Simulator** view and clicking through it with real OS-level taps. Built to AVOID
the two Unity-MCP calls that hard-crash the Editor (a documented Unity bug), so
the verify loop never beachballs.

**macOS only** — uses `screencapture`, Swift CoreGraphics/AppKit, and `CGEvent`.

## ⛔ Never do these — they freeze/crash Unity
- **Never** call `get_components` / component introspection (via any Unity MCP) on
  UI objects — Canvas, RectTransform, Button, CanvasScaler, GraphicRaycaster.
  Triggers infinite Newtonsoft.Json recursion + a `ValidTRS()` assertion →
  beachball. Documented Unity bug; no patch, avoidance only. (Both the official
  `com.unity.ai.assistant` MCP and community MCPs share this landmine.)
- **Never** use camera-capture / scene-view multi-angle capture MCP tools (heavy render → crash).
- **One MCP call at a time** — let each return before the next; never batch.

## Helper (OS-level — never touches Unity's main thread)
`scripts/capture-sim.sh` (run via Bash):
- `capture-sim.sh winid` — current Unity editor window id (changes when Unity restarts).
- `capture-sim.sh shot [out.png]` — bring Unity forward + screenshot the editor window; prints the PNG path. **Read** it to see the screen. Defaults to `/tmp/unity_sim.png`.
- `capture-sim.sh tap <fracX> <fracY>` — real click at a fraction of the window (x→right, y→down, 0..1), estimated from a prior screenshot. `--single` skips the focus-click.

Editor control uses only LIGHT Unity-MCP calls (if a Unity MCP is connected):
Play / Pause / Stop / GetState, and execute custom editor menu items. The
screenshot + tap helpers need NO MCP — MCP is only required to drive Play mode or
run menu commands.

## The loop
1. Make your change. If it's applied via an editor menu command, run that menu item via your Unity MCP (one call).
2. (MCP) GetState → confirm it's not compiling/importing.
3. (MCP) Play for live gameplay/HUD, or stay in edit mode for menu screens.
4. `capture-sim.sh shot /tmp/s.png` → **Read** `/tmp/s.png`.
5. Navigate: estimate the target as a FRACTION of the window from the screenshot, then `capture-sim.sh tap <fx> <fy>`; `shot` + Read again to confirm the result.
6. (MCP) Pause / Stop when done.

## Gotchas (learned the hard way)
- **Play-mode frames go stale when Unity is in the background** — the on-screen Game view stops repainting. `shot` activates Unity first to force a repaint; always use it, not raw `screencapture`.
- **First click after Unity comes forward is swallowed** (it only focuses the Game-view panel). `tap` handles this: focus-click + action-click when Unity wasn't already frontmost, else a single click. Force one with `--single`.
- **Window id changes on Unity restart** — the helper re-looks-it-up every call; never hardcode it.
- **Fractions:** x = pixels_from_left / image_width, y = pixels_from_top / image_height. UI centered on screen sits near x≈0.5; bottom buttons land high in the y range.

## One-time macOS setup
Grant your terminal app two permissions in System Settings → Privacy & Security:
**Screen & System Audio Recording** (for `screencapture`) and **Accessibility**
(for synthetic clicks). Then quit & reopen the terminal.

## Recovery — if a bad MCP call already froze Unity
Force-quit Unity, then: `pkill -f relay_mac_arm64` (force `kill -9` any stuck
relays) and `rm -f <your-unity-project>/Temp/UnityLockfile`, then reopen.
Orphaned MCP relays cache the poisoned session and replay it on reopen, so they
must be killed.

## Why this works
Unity MCP servers run every command on Unity's single main thread; introspecting
a UI object serializes a cyclic graph (RectTransform ↔ Canvas) with
Newtonsoft.Json and recurses until the Editor beachballs. This skill does all
visuals and clicks at the OS level instead, so it can never trip that bug.
Unity's own troubleshooting note:
<https://docs.unity3d.com/Packages/com.unity.ai.assistant@2.7/manual/troubleshoot/unity-mcp-troubleshooting.html>
