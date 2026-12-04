# Testing report - Milestone 1

## Done where the code was written
Godot and the Android SDK were not available there, so **no GDScript, shader or APK has been
compiled or run**. Only file-level checks were made: the workflow parses as YAML and every
`res://` path points to an existing file.

## Done automatically by GitHub Actions (pending)
- Project import
- `tests/smoke_test.gd`: terrain heights, landing, joystick walk, run, jump, camera drag,
  crouch, swimming, pause and resume
- The test must reach its final "0 failure(s)" line; script errors fail the build
- APK export and signature check
- Render under a virtual display: shader errors fail the build and a screenshot is saved
  (desktop OpenGL on the build server, so it does not prove phone behaviour)

## Needs a real phone
- Install and launch
- Frame rate (shown top-left)
- Touch controls with several fingers
- Screen scaling, notch overlap, back button
- Look of terrain, water and sky
