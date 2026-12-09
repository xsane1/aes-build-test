# DJ Live Lighting

Android-only Flutter prototype for photo-based lighting animation. Separate from the Sound Wallpapers repository.

## Implemented
- Import a real photo with the Android system photo picker. Local files only; no upload or account.
- Portrait 9:16 canvas, drag light anchors, select and remove up to 48 lights.
- PAR lens and soft wash, layered moving-head beam with core and falloff, LED bar, additive blending.
- Colour, angle, size, intensity, enable/disable, global beam haze and master brightness.
- Steady, pulse, chase and sweep patterns with simulated BPM; edit and preview modes.
- Frame updates capped near 30 FPS and paused when the editor is not in the foreground.
- Save and reopen one local project, including photo and JSON configuration.

The renderer uses Flutter CustomPainter and gradients in this first increment; it is a 2D optical approximation, not physically based lighting or a native OpenGL wallpaper engine. No fixture photos, realistic occlusion masks, audio input, wallpaper installation, server, ads, or video export yet. No external photo is bundled. Real-device visual and performance testing is required.

## Build
Use Flutter stable, Android SDK and Java 17. Run python3 bootstrap.py, flutter pub get, then flutter build apk --debug. GitHub Actions is manual only. No APK build should be triggered without request.

Next increment: reusable realistic fixture textures and masks, improved beam shader and native Kotlin WallpaperService; then permission-aware music reaction.
