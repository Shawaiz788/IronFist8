# Iron Fist 8 • Rooftop Circuit

Open **index.html** in a browser and press **Enter** twice for an arcade match. Select **Training** and press **C** for a guided first combo. All game files are local. WebGL draws the 3D fighters and arena, with a Canvas fallback if WebGL cannot start.

![Rooftop Circuit title screen](screenshots/title-3d.jpg)

## Play modes

- **Arcade Run** pits you against all four other fighters. Choose the first rival. After a loss, retry the current bout. Each victory earns 1,000 points plus five per remaining health point, ten per remaining second, and 500 for a shutout. The best score is stored locally when browser storage is available.
- **Local Versus** supports two players on one keyboard or standard gamepads. In Settings you can assign a single controller to either player.
- **Training** restores health between exchanges. C or the controller’s Select button cycles five drills and free training. Q cycles dummy behavior and E resets positions. The training panel shows the last attacks and their timing in simulation frames at 60 ticks per second.
- **Field Guide** lists controls and move data. Press H during a fight to open it, then Esc to return to pause. Settings include CPU difficulty, match rules, resolution, camera shake, sound, touch controls and two rooftop lighting options.

![Vale lands a counter against Onyx](screenshots/fight-3d.jpg)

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

1. Double-tap toward the opponent to dash. Hold away to guard high and mid strikes. Hold down and away to guard lows.
2. Get close, release the direction, then tap **1 → 2 → 3 → 4**, pressing each next button as the previous attack connects. A miss ends the string.
3. Launch with **down + 2** and follow with **1 → 2**. Tap down and forward to parry a low. Press either punch during a throw to break it.
4. Sidestep straight attacks with up. Hold down and tap up for the opposite direction. Sweeps and several arcing strikes track sideways movement.
5. Use the special button at full meter for Overdrive. Forward + 1 still performs the regular signature attack.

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

The tests exercise the combat simulation, training drills and arcade progression with a seeded random source. The build writes a static site to **dist/** and a standalone offline copy to **dist/IronFist8.html**. The standalone copy includes the scripts, sound effects, icon and Three.js license.

The models use procedural joint animation with two-bone inverse kinematics in **rig.js**. **arena.js** batches the meshes and handles lighting, camera and impact effects. **effects.js** contains embedded Sound effects. Three.js is bundled under its [MIT license](three.LICENSE.txt).
