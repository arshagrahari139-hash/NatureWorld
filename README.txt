 NATURE WORLD - Godot 4 starter project

Open project.godot in Godot 4 (standard, not .NET). For your Intel HD 4600 PC,
select Compatibility renderer in the editor if Mobile/Vulkan fails. For Android
switch renderer to Mobile (Vulkan) before export. Save project before exporting.

Controls: Android: left lower screen drag = move, right screen swipe = look,
JUMP button = jump. PC: WASD, right mouse drag to look, Space to jump.

This is a procedural first-person exploration prototype, not a finished AAA game.
No external assets. 60 FPS cap, 720p design, 0.8 3D scale. FPS not tested on device.
The terrain is 180x180 units, river, trees, rocks, sky and fog. No waterfall or
save system yet. Trees are decorative and do not have collision.

APK: install matching Godot export templates, configure Android SDK/JDK in
Editor Settings > Export > Android, then Project > Export > Add Android.
Export APK (debug) and install on your own phone. Android device must support
Vulkan. If not, use Compatibility renderer and export again. Do not expect
Vulkan on Intel HD 4600; Compatibility uses OpenGL. See official Godot Android
export documentation for SDK versions matching your installed Godot release.
