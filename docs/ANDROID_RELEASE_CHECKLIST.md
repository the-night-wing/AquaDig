# Android release checklist

Engine: **Godot 4.7.2-stable**, Compatibility renderer, portrait. Package: `com.thenightwing.aquadig`.

## One-time setup (local machine, never committed)

- [x] JDK 17 and the Android SDK are set in Editor Settings → Export → Android (already configured on the dev machine).
- [x] A debug keystore exists (`%APPDATA%/Godot/keystores/debug.keystore`) and is used automatically for debug exports.
- [x] Godot 4.7.2 export templates installed (official .tpz, SHA512 verified). Project setting `import_etc2_astc` is enabled (required for Android).
- [ ] Create a **release keystore** outside the repo. Enter its path and password in the export dialog or through the
      `GODOT_ANDROID_KEYSTORE_RELEASE_*` environment variables. Never put them in `export_presets.cfg`.

## Debug smoke build (spec P0/P7 acceptance)

```bash
godot --headless --path . --export-debug "Android" build/android/AquaDig-debug.apk
adb install -r build/android/AquaDig-debug.apk
adb shell monkey -p com.thenightwing.aquadig 1
```

Check on the device:

- [ ] Launches to the family home in portrait; the intro dialogue plays.
- [ ] The touch arrows respond, including two thumbs at once. Drill, dock and sell all work.
- [ ] Home button or an incoming call during a dive pauses it, and oxygen doesn't drain while backgrounded.
- [ ] Android Back during a dive opens the pause menu (it doesn't quit).
- [ ] Kill the app from recents mid-dive, relaunch: the dive resumes, paused, with the same cargo and oxygen.
- [ ] Airplane mode: everything works (no network use; the INTERNET permission is off).
- [ ] Frame time on a low-end and a mid-range phone (aim for 60 fps, 30 fps minimum). Record results in `BALANCE_NOTES.md`.

## Release build (AAB)

- [ ] Turn on `gradle_build/use_gradle_build` and set `gradle_build/export_format` to AAB. Install the Android build template.
- [ ] Bump `version/code` and `version/name` (also `application/config/version`).
- [ ] Add launcher icons (192×192 and 432×432 adaptive foreground/background) rendered from `icon.svg`.
- [ ] Target API level meets the current Play requirement. Check the Data safety form: no data collected.
- [ ] Privacy policy URL (required even for a no-data app with a kids-adjacent art style). Make deliberate audience
      and Families policy choices.
- [ ] Upload to the internal testing track. Install from Play on two devices.

## Optional platform services (only after the above is stable)

- **Play Games achievements:** install a godot-play-game-services release that matches 4.7.2 and enable
  it in the Gradle build. Fill in `data/play_achievement_ids.json` with the Play Console IDs, then confirm the
  singleton and method names in `scripts/platform/android_play_games.gd`. Unlocks queue locally
  (`achievements.pending_sync`) and sync at most once after sign-in, and sign-in never blocks play.
- **Rewarded ads / IAP:** not implemented on purpose (spec §18: no forced ads, nothing family-related behind a paywall).
  If ever added: use one placement (a double fishing-net claim), add consent management, and use test ad IDs during development.
