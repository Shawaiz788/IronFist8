# Iron Fist 8 • Rooftop Circuit

Open **index.html** in a browser and press **Enter** twice for an arcade match. Select **Training** and press **C** for a guided first combo. All game files are local. WebGL draws the 3D fighters and arena, with a Canvas fallback if WebGL cannot start.

![Rooftop Circuit title screen](screenshots/title-3d.jpg)

## Play modes

- **Arcade Run** pits you against all four other fighters. Choose the first rival. After a loss, retry the current bout. Each victory earns 1,000 points plus five per remaining health point, ten per remaining second, and 500 for a shutout. The best score is stored locally when browser storage is available.
- **Local Versus** supports two players on one keyboard or standard gamepads. In Settings you can assign a single controller to either player.
- **Training** restores health between exchanges. C or the controller’s Select button cycles six drills and free training. Q cycles dummy behavior and E resets positions. The training panel shows the last attacks and their timing in simulation frames at 60 ticks per second.
- **Field Guide** lists controls and move data. Press H during a fight to open it, then Esc to return to pause. Settings include CPU difficulty, match rules, resolution, camera shake, sound, touch controls and arena selection.

![Rook lands a high kick against Vale](screenshots/fight-3d.jpg)

## Graphics

Choose **Settings → Graphics → Arena → Circuit Dome** for an enclosed stadium with moving lights and illuminated cage panels. The two rooftop options are **Sunset** and **Midnight**. Existing settings are preserved. On lighter hardware, choose **Lite** to reduce the number of beams and disable the extra impact light.

Open **Settings → Graphics** from the title screen or pause menu. Press Q or E to switch tabs. Auto resolution follows the window and pixel density. Auto aspect ratio adjusts the camera to the available landscape area. Other choices are 16:10, 16:9, 4:3, 5:4, 3:2, 21:9 and 32:9. Portrait touch controls sit below the arena.

- For a **1920 × 1200** laptop, select fullscreen and leave both settings on **Auto**. To lock the size, select **16:10** and cycle resolution to **1920 × 1200**.
- **Dynamic** adjusts the 3D pass during fights and caps it at 1920 pixels wide. Text stays at the output resolution. For more speed, try **Lite**, **67%** render scale and the optional **30 FPS** display limit. The combat simulation stays at 60 ticks per second.
- For a sharper image, select **100%** render scale. Fixed output widths range from 640 to 3840 pixels. Large framebuffers require more GPU memory. **Reset Graphics** restores the defaults.

![Graphics settings](screenshots/graphics.jpg)

## Controls

Move through menus with the arrow keys, use Enter to confirm and Esc to go back. On fighter select, A and D change the left fighter and the arrow keys change the right fighter.

| Action | Player 1 | Player 2 | Standard pad |
| --- | --- | --- | --- |
| Move | A / D | ← / → | D-pad / stick |
| Sidestep / crouch | W / S | ↑ / ↓ | Up / down |
| Punches 1 and 2 | F / G | J / K | X / Y |
| Kicks 3 and 4 | V / B | N / M | A / B |
| Throw / special | R / T | I / O | LB / RB |
| Pause | Esc | P | Start |

Touch controls appear after a touch input in Auto mode. Play in landscape and slide the directional controls diagonally to guard low. Tap the drill, dummy and reset buttons in Training.

## Your first fight

Press **H** to check the six Field Guide pages. Use the tabs or left and right arrows. **F3** toggles the debug overlay. Teal shows the target volume. A strike turns red on active frames. Attack timing, travel, damage and chains live in **moves.js**.

1. Double-tap toward the opponent to dash. Hold away to guard high and mid strikes. Hold down and away to guard lows.
2. Get close, release the direction, then tap **1 → 2 → 3 → 4**, pressing each next button as the previous attack connects. A miss ends the string.
3. Launch with **down + 2** and follow with **1 → 2**. Tap down and forward to parry a low. Press either punch during a throw to break it.
4. Sidestep straight attacks with up. Hold down and tap up for the opposite direction. Sweeps and several arcing strikes track sideways movement.
5. Use the special button at full meter for Overdrive. Forward + 1 still performs the regular signature attack.

### Carry an opponent across the stage

In Training, press **C** six times to reach **Air Carry**. Press **S + G** together and release S. Tap **F**, **G**, **V**, then **B** as each preceding hit lands. Watch the floor emblem to judge the distance covered. If you get too close to the wall, press **E** to start again.

Each attack has a step during startup. A clean hit sends the rival back and grants a second step that continues through the next command. Blocks limit pushback. A missed strike only takes the initial step. A launcher followed by four quick strikes keeps the rival airborne until the finisher. The camera follows their movement with a short delay.

| Fighter | Style | Signature | Back + 2 |
| --- | --- | --- | --- |
| Rook | Boxing | Check hook | Slip cross |
| Vale | Kickboxing | Wheel kick | Orbit kick |
| Onyx | Power | Hammer | Fault line |
| Mesa | Clinch | Breakwater | Tide hook |
| Iris | Karate | Half moon | Piercing fist |

## Build and test

Run these commands in the repository root with Node.js.

~~~sh
node test.mjs
node build.mjs
~~~

Use Node.js 20 or newer. The tests exercise skinning, pose continuity, combat, training drills and arcade progression. The build writes a static site to **dist/** and a standalone offline copy to **dist/IronFist8.html** with scripts, assets, effects and credits. The GitHub Actions web job runs these same commands and packages the site.

## Characters and animation

The local edition uses the supplied Mixamo **Ninja** for Rook, Onyx and Mesa, and **Exo Gray** for Vale and Iris. The five styles share two character meshes. The game plays Fighting Idle and samples Boxing and Illegal Knee using Three.js GLTFLoader and AnimationMixer. **match.js** adjusts timing, positions the hands and feet, and animates additional strikes, reactions and steps with inverse kinematics. Lite uses simpler materials on the same rigs.

### Rebuilding the local character pack

The game includes both fighters and their animations in **assets/models/match.js**. The FBX originals, standalone GLBs and reference video stay local. To regenerate it on Windows, place Ch24_nonPBR.fbx, Exo Gray.fbx, Fighting Idle.fbx, Boxing.fbx and Illegal Knee.fbx in the project root, then run the following commands.

~~~sh
npm install --prefix builds/loader --no-audit --no-fund fbx2gltf@0.9.7-p1 sharp@0.33.5
node tools/prepare-match.mjs
node tools/test-idle.mjs
node test.mjs
node build.mjs
~~~

### Builds without the local pack

When the local pack is absent, the build uses two adapted [Vinish athletic base bodies](https://vinish.dev/free-3d-models/base-bodies) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). **human.js** skins the fighters and shades their outfits. **rig.js** blends CMU Graphics Lab boxing capture 14_01 and front kick 135_04 with procedural animation. This fallback uses distance and level checks for combat. Run `node test.mjs --fallback` to test that path.

See [asset sources and acknowledgments](CREDITS.txt) and the [Three.js license](three.LICENSE.txt). The game includes the processed assets, so playing and building require no downloads. To regenerate them, place the two GLBs listed in the credits in **builds/sources/** as **man.glb** and **woman.glb**, and the two BVHs there as **14_01.bvh** and **135_04.bvh**. Run `python tools/pack.py` and `python tools/motion.py` from the repository root with NumPy, Pillow and SciPy available.
