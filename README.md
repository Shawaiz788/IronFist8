# Iron Fist 8 • Rooftop Circuit

A fast-paced, single-file 2D rooftop fighting game built with HTML5 Canvas and Web Audio—playable directly in the browser with zero external dependencies.

**[Play Now at ironfist8.vercel.app](https://ironfist8.vercel.app)**

---

## Screenshots

### Main Menu
![Main Menu](screenshots/menu.jpg)

### Character Select
![Character Select](screenshots/character-select.jpg)

### Rooftop Combat
![Gameplay](screenshots/gameplay.jpg)

---

## Features

- **5 Playable Fighters** — Each with distinct visual design, fighting style, and signature special move.
- **Game Modes**
  - **Local Versus** — 2-player head-to-head on one keyboard or with gamepads.
  - **Arcade / CPU** — Battle against an AI opponent with adjustable difficulty (`Rookie`, `Rival`, `Expert`).
  - **Practice Mode** — Train combos and spacing against configurable dummy behaviors (`Still`, `High Guard`, `Low Guard`, `Guard All`, `Jab Back`, `Low Kick`).
  - **Field Guide** — In-game move list and mechanics reference.
- **Full Combat System** — High/mid/low strikes, target chains, throws, parries, dashes, wall splats, overdrive bursts, and input buffering.
- **Flexible Controls** — Keyboard (1P & 2P), automatic Gamepad support, and smart on-screen Touch Controls (hidden until touch is used, with a quick `PAD ON/OFF` toggle).
- **Customizable Settings** — Round timer, wins needed, resolution scaling (`360p`–`1080p`), camera shake, audio volume, and Sunset / Midnight rooftop arenas.

---

## Fighter Roster

| Fighter | Style | Signature Move |
| :--- | :--- | :--- |
| **ROOK** | Boxing | Check Hook |
| **VALE** | Kickboxing | Wheel Kick |
| **ONYX** | Power | Hammer |
| **MESA** | Clinch | Breakwater |
| **IRIS** | Karate | Half Moon |

---

## Controls

| Action | Player 1 (Keyboard) | Player 2 (Keyboard) |
| :--- | :---: | :---: |
| **Move / Jump / Crouch** | `W` `A` `S` `D` | `↑` `←` `↓` `→` |
| **Light / Heavy Punch** | `F` / `G` | `J` / `K` |
| **Light / Heavy Kick** | `V` / `B` | `N` / `M` |
| **Throw / Overdrive** | `R` / `T` | `I` / `O` |
| **Pause / Back** | `Esc` or `P` | `Esc` or `P` |
| **Practice Dummy / Reset** | `Q` / `E` | — |

> **Gamepads & Touch:** Plug in any standard controller and press **A** to connect. On touch devices, tap the screen to bring up the virtual pad or toggle it anytime using the **PAD ON / OFF** button in the top-right toolbar.

---

## Running Locally

Open `index.html` directly in any modern browser, or build the `dist/` bundle:

```bash
node build.mjs
```

The built files (`dist/index.html` and `dist/favicon.svg`) are ready for static hosting (e.g., Vercel).
