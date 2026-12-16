# Project Swing

First playable Godot 4 prototype: a minimalist 3D physics gymnast game.

## Included
- Rigid-body gymnast built from connected body parts
- Three horizontal bars
- Grab, release, regrab counter, reset
- Touch-friendly on-screen buttons
- GitHub Actions Android export workflow

## Android build
Create an Android export preset in Godot Editor named exactly **Android**, configure Android SDK/JDK and matching export templates, set package name to `com.projectswing.game`, and commit `export_presets.cfg`. Then run the GitHub Actions workflow. Download the APK from the workflow run's Artifacts section.

This is an early prototype; physics, touch layout and Android export settings still need validation on-device.
