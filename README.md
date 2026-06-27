# unity-sim-verify

A **Claude Code skill** that lets an AI agent *see* and *click through* a running
Unity game — by screenshotting the Editor's Game / Device-Simulator view and
issuing real OS-level taps — **without** triggering the Unity-MCP calls that
hard-crash the Editor.

> **macOS only.** It relies on `screencapture`, Swift CoreGraphics/AppKit, and
> `CGEvent` synthetic input.

## The problem it solves

When an agent edits Unity UI in one window, it can't see the result — so you end
up screenshotting the Simulator and re-prompting every fix by hand. The obvious
fix (have the agent introspect/capture via a Unity MCP) backfires: two Unity-MCP
calls **hard-crash the Editor** (a documented Unity bug):

1. **`get_components` / component introspection on UI objects** (Canvas,
   RectTransform, Button, GraphicRaycaster) → infinite `Newtonsoft.Json`
   recursion + a `ValidTRS()` assertion → beachball. No patch exists; the official
   `com.unity.ai.assistant` MCP *and* community MCPs share this landmine.
   See Unity's own note:
   <https://docs.unity3d.com/Packages/com.unity.ai.assistant@2.7/manual/troubleshoot/unity-mcp-troubleshooting.html>
2. **Camera / scene-view capture MCP tools** (heavy render) → crash.

`unity-sim-verify` sidesteps all of it: **all visuals and clicks happen at the OS
level and never touch Unity's main thread.** A Unity MCP is used only for *light*
control (Play / Pause / Stop, run a menu command) — and even that is optional.

## What it does

- **See** any screen: screenshot the Unity editor window, read it back.
- **Click** anything: real OS taps at a point given as a fraction of the window —
  works regardless of how a button is wired (custom `IPointerClickHandler`,
  EventTrigger, new Input System, etc.).
- **Drive** the game: walk menus → start a run → reach the in-combat HUD, with
  Play/Pause/Stop via light MCP.

## Requirements

- macOS (tested on recent versions; uses Swift toolchain that ships with Xcode
  Command Line Tools — `xcode-select --install` if `swift` is missing).
- Unity Editor open with the **Game** or **Device Simulator** view visible.
- **Terminal permissions** (System Settings → Privacy & Security):
  - **Screen & System Audio Recording** — for `screencapture`.
  - **Accessibility** — for synthetic clicks.
  - Grant them to your terminal app, then quit & reopen it.
- *(Optional)* A Unity MCP connected to your Claude Code session if you want the
  agent to enter Play mode / run editor menu commands. The screenshot + tap
  helpers work with **no MCP at all**.

## Install

Copy the `capture-sim/` folder into a Claude Code skills directory:

```bash
# project-local (shared with your repo):
cp -R capture-sim /path/to/your/project/.claude/skills/

# or user-global (all your projects):
cp -R capture-sim ~/.claude/skills/
```

Then in Claude Code, invoke `/capture-sim`, or just let the agent pick it up
automatically after a UI change (its description tells the agent to use it).

## Usage

```bash
capture-sim/scripts/capture-sim.sh winid              # Unity editor window id
capture-sim/scripts/capture-sim.sh shot /tmp/s.png    # activate Unity + screenshot -> prints path
capture-sim/scripts/capture-sim.sh tap 0.47 0.83      # real click at 47% across, 83% down
```

The agent loop: *(optional)* run a menu command via MCP → `Play` → `shot` → Read
the PNG → `tap` to navigate → `shot` again → `Stop`. See
[`capture-sim/SKILL.md`](capture-sim/SKILL.md) for the full workflow, the
crash-avoidance rules, and the hard-won gotchas (stale background frames, the
first-click-is-swallowed focus quirk, window-id changes on restart).

## If Unity beachballs

If a bad MCP call already froze the Editor: force-quit Unity, then

```bash
pkill -f relay_mac_arm64                    # kill orphaned MCP relays (kill -9 any stuck ones)
rm -f /path/to/your/unity/project/Temp/UnityLockfile
```

and reopen. Orphaned relays cache the poisoned session and replay it on reopen,
so they must be killed.

## License

**Apache License 2.0** — see [LICENSE](LICENSE) and [NOTICE](NOTICE).

You may use, modify, and redistribute this (including commercially), but you
**must retain the attribution notice** in [NOTICE](NOTICE) when you redistribute
or build on it, and state any changes you made. (Per Apache 2.0 §4.)
