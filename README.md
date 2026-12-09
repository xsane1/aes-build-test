# DJ Live Lighting

Android-only Flutter prototype for photo-based lighting animation. Separate from the Sound Wallpapers repository.

## Implemented
- Import a real photo with the Android system photo picker. Local files only; no upload or account.
- Portrait 9:16 canvas, drag light anchors, select and remove up to 48 lights.
- PAR lens and soft wash, layered moving-head beam with core and falloff, LED bar, Retro Wheel (three- or four-leaf rotating fixture with honeycomb panels, independent amber COB and RGB light masks), and 2/4/8-eye blinder with soft pulses. Additive blending.
- Optional original transparent SVG fixture bodies for all five types, retained even when lights are off. Body/effect-only switch, signed rotation speed and optional stylized Sharpy gobo.
- Colour, angle, size, intensity, enable/disable, global beam haze and master brightness.
- Steady, pulse, chase and sweep patterns with simulated BPM; edit and preview modes.
- Frame updates capped near 30 FPS and paused when the editor is not in the foreground.
- Save and reopen one local project, including photo and JSON configuration.

The renderer uses Flutter CustomPainter and gradients in this first increment; it is a 2D optical approximation, not physically based lighting or a native OpenGL wallpaper engine. Fixture bodies are original reference-inspired SVG image assets rasterized once at startup, not licensed product photographs or verified photorealistic reproductions. No realistic occlusion masks, audio input, wallpaper installation, server, ads, or video export yet. No external photo is bundled. Real-device visual and performance testing is required.

## Build
Use Flutter stable, Android SDK and Java 17. Run python3 bootstrap.py, flutter pub get, then flutter build apk --debug. GitHub Actions is manual only. No APK build should be triggered without request.

Next increment: reusable realistic fixture textures and masks, improved beam shader and native Kotlin WallpaperService; then permission-aware music reaction.

## Fixture references
Three-leaf rotating maple leaf / SP511-style light and four-leaf honeycomb fan, based on supplied visual references and https://www.djlightsindia.com/product/led-par-lights-sp511-retro/ and https://shop.osmicproductions.com.au/product/four-leaf-rotating-led-retro-effect-light-leaf-4/. No retailer images or logos are bundled.

## Fixture update
Wheel wing and center lens assets split; the center stays stationary. Individual fixture programs, beam gain (0–400%), width, soft edges, sweep range, color cycle and prism-style split beams. Blinder per-eye chase/alternate with softened pulses. All effects are 2D visual simulations; no rapid strobe, real DMX, or music input. Existing project JSON fields default safely when absent. Manual APK workflow unchanged.

PAR and beam fixture artwork refined against front-view 54-LED PAR and 230W 7R moving-head product references: full yoke, optical bezel, reflector facets, side knobs, controls and vents. Original SVG artwork, not product photography. Renderer aligns the 54 PAR emitters to the corresponding lens positions. Actual device rendering and visual acceptance remain untested.

## PAR LED patterns
All LEDs and triangle group modes use the unchanged 54 round lens positions. Each fixture can independently set triangle orientation, soft directional wash angle, spread, strength, and an approximate localized reflection. Fast RGB cycles through saturated green/red/blue/cyan/purple/amber at a steady light output with short crossfades; its speed uses the existing effect speed control. No physical floor or geometry detection. Existing project files default to the full LED face. No APK build triggered.

Triangle RGB program: one PAR fixture switches green, blue and red triangular LED groups sequentially at the selected effect speed, using equal-size triangle masks at base angle + 0°, + 40°, + 80°. A 120° rotation would reproduce the same equilateral triangle, so 40° increments give distinct patterns. Fast RGB with Triangle selected uses the same program; full-face Fast RGB remains unchanged. LED lens positions, housing and wash orientation stay fixed; wash and spill color follow the active group. No APK build triggered.

Triangle RGB and Fast RGB with Triangle selected now use a 150 ms complete blackout between fixed green, blue and red groups at all supported effect speeds. The fixture housing and lenses remain visible while emission, bloom, wash and reflection are off. No angle interpolation or color crossfade. Full-face RGB and other fixtures are unchanged.

PAR optics updated from concentric rings to a 54-lens staggered triangular lattice inspired by the user's real PAR reference. Both the transparent housing and live emission use the same fixed coordinates. Rows: 3/6/7/8/6/8/7/6/3. The default 0/40/80-degree triangle masks each select 27 lenses; arbitrary starting angles may vary slightly due to discrete lenses. Existing RGB step blackout and all other fixture types unchanged. Original artwork; visual comparison on Android still pending.

## Extended fixture library
Six additional original transparent fixture assets: 16-segment frosted MI bar, 36-lens MI bar, 24-segment RGB tube, 5×5 matrix, 18-eye curtain beam bar and 8-eye laser bar. Reference families: https://koshielectronics.in/products/pixel-led-mi-bar ; https://neopixels.in/collections/pixel-mi-bar ; https://www.lighting.atipro.in/product/ati-pro-sp45-1810-w-curtain-pixel-bar-light/ ; https://audiomaxx.in/collections/zade-light ; https://www.djlightsindia.com/product/laser-lights-sp08r/. Per-pixel rainbow, chase, bounce, center-out, wave, alternate and matrix cross/diamond; beam fan for curtain and laser. Visual simulation only; no actual laser or DMX control. Asset shapes are original vector illustrations, not copied photos. No build or device test performed.

## Reference-based optical behavior
MI bar independent pixel groups, diffuser and additional wipe/scanner programs; wider curtain optics (25–60 degree reference) vs narrow laser tracing; matrix letter masks; Sharpy 8-facet prism and split color; optional fixed 18R/18G/18B PAR mode preserving triangle blackout; separate Retro amber COB, RGB wing and fixed center dimmers; warm blinder hit; corrected legacy LED bar lens alignment. Visual approximations, not exact DMX profiles or photometric simulation. References: Koshi Pixel LED Mi Bar, ATI SP45, DJ Lights India SP08R and SP511, Cameo MATRIX PANEL 10 W RGB, SparkWorld 54 LED RGB PAR, Claypaky Sharpy. No APK build or device test.

Sharpy gobo now uses lens-origin patterned rays rather than disconnected floating spots. Split color uses a contrasting hue derived from the selected color. This is an illustrative aerial effect, not the exact manufacturer's fixed gobo wheel.
