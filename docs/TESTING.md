# Testing report - Milestone 1

## Done where the code was written
Godot and the Android SDK were not available there, so **no GDScript, shader or APK has been
compiled or run**. Only file-level checks were made: the workflow parses as YAML and every
`res://` path points to an existing file.

## Done automatically by GitHub Actions (pending)
- Project import
- `tests/smoke_test.gd`: terrain heights, landing, joystick walk, run, jump, camera drag,
  crouch, swimming, pause and resume
- Fails on script or shader errors
- APK export and signature check

## Needs a real phone
- Install and launch
- Frame rate (shown top-left)
- Touch controls with several fingers
- Screen scaling, notch overlap, back button
- Look of terrain, water and sky
