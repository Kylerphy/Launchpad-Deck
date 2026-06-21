# LaunchpadDeck

Turn an old Novation **Launchpad** MIDI controller into a programmable macOS **Stream Deck**.
Native SwiftUI app, CoreMIDI only — no Electron, no web tech, tiny footprint.

> ⚠️ This is a vibe-coded hobby app. It works, but the code is not production-grade.
> It's on GitHub so anyone can rebuild it, fix it, or make it their own.

## Features

- Detects Launchpads over CoreMIDI (hot-plug aware): **Mini / S / MK1** (classic) and **MK2**.
- Map each of the 64 pads to an action:
  - Keyboard shortcut
  - Open app / file / folder / URL
  - Run a shell command or AppleScript
  - System actions (volume, mute, play/pause, next/prev, brightness, sleep display)
- **LED feedback** with a custom RGB color per pad (true RGB on MK2 via SysEx; red/green approximation on classic models).
- Multiple **profiles** and **pages**; switch pages physically with the Launchpad's right-column scene buttons.
- Lives in the **menu bar** (no Dock icon).
- Profiles saved as JSON in `~/Library/Application Support/LaunchpadDeck/`.

## Requirements

- **macOS 26 (Tahoe) or newer** — the UI uses Apple's Liquid Glass (`glassEffect`).
- Xcode 16+ to build.

## Build & run

```bash
open LaunchpadDeck.xcodeproj
# then press ▶ (Run) in Xcode
```

Some actions (keyboard shortcuts, media keys, brightness) need **Accessibility**
permission: System Settings → Privacy & Security → Accessibility.

## Make a distributable .dmg

```bash
./make_dmg.command
```

Builds a universal (Apple Silicon + Intel), ad-hoc-signed `LaunchpadDeck.dmg`.
The app is **not** notarized, so on first launch macOS asks for manual confirmation —
see `LaunchpadDeck_Installation_Guide.txt`.

## Project layout

```
LaunchpadDeck/
├─ Models/        data: PadAction, Profile, LEDColor, LaunchpadDevice
├─ MIDI/          CoreMIDI manager + Launchpad protocol (notes ↔ grid, LED SysEx)
├─ Actions/       executing actions + system actions
├─ Profiles/      JSON load/save
├─ ViewModels/    DeckViewModel (app state, dispatch, LED rendering)
├─ Views/         SwiftUI UI (grid, panels, editor, background)
└─ Utilities/     theme, key capture, permissions, logging
```

## License

MIT — see [LICENSE](LICENSE).
