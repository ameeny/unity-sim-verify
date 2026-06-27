#!/bin/bash
# unity-sim-verify — Unity Simulator capture & control helper.
# Copyright 2026 Ameen Yarkhan. Licensed under the Apache License, Version 2.0.
# See LICENSE and NOTICE at the repository root.
# macOS only; OS-level, so it never touches Unity's main thread.
#
#   capture-sim.sh winid                 -> print the Unity editor window id
#   capture-sim.sh shot [out.png]        -> bring Unity forward + screenshot the editor window; prints the PNG path
#   capture-sim.sh tap <fracX> <fracY>   -> real click at a fraction (0..1) of the window (x→right, y→down)
#   capture-sim.sh tap <fx> <fy> --single-> single click (skip the focus-click)
#
# Fractions are read off a prior `shot`. Requires the terminal to have Screen
# Recording (for screencapture) and Accessibility (for clicks) permissions.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
SWIFT="$DIR/sim.swift"

case "${1:-}" in
  winid)
    swift "$SWIFT" winid ;;
  shot)
    swift "$SWIFT" activate >/dev/null   # so the Game view repaints in play mode
    OUT="${2:-/tmp/unity_sim.png}"
    WID="$(swift "$SWIFT" winid)"
    screencapture -o -x -l "$WID" "$OUT"
    echo "$OUT" ;;
  tap)
    swift "$SWIFT" tap "${2:?need fracX}" "${3:?need fracY}" "${4:-}" ;;
  *)
    echo "usage: capture-sim.sh winid | shot [out.png] | tap <fracX> <fracY> [--single]"; exit 2 ;;
esac
