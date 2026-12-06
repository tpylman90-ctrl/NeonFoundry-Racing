# Neon Foundry Racing

**Neon Foundry Racing** is a combat-free, Android-first open-world hover racer. This is the main product repository.

## Current playable project: Exotic Drive v47

Open [`open-world/`](open-world), the current Godot project. It includes the Hollow Creek story, the Glasswater world and road network, and Free Drive with the Axiom Codex Helix.

1. Clone this repository.
2. Run `python3 open-world/restore_assets.py` from the repository root (Python 3.11+). This verifies and unpacks the binary game assets stored in this Git branch. All scripts, scenes, project settings, and attribution files are directly browsable in Git.
3. Open `open-world/project.godot` in **Godot 4.7.2** and let Godot import the assets. The current Android preview uses the Compatibility renderer.
4. Run `godot --headless --path open-world --fixed-fps 60 --script res://tests/launch_menu_exotic_smoke.gd -- --touch-preview` to check the title menu and Exotic Free Drive.

Android signing keys and player saves are not included. Configure your own Android SDK, export templates, and signing when building for a device. Asset credits are also available from the game menu.

## Earlier development

The original garage foundation in [`game/`](game), its existing CI workflows, and the prior design and pipeline documentation remain intact. They are not the current open-world build. See the [earlier foundation README](docs/foundation-readme.md) for that project.
