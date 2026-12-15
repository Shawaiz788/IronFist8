# IRON FIST 8 — Cross-Platform 3D Fighting Game (iOS / iPadOS, Android, Windows)

A custom **Tekken 8–inspired 3D martial arts fighting game** built in **Godot 4.3**, designed for **local 2-player multiplayer** (2 controllers, 1 controller + on-screen touch, dual touch, or dual keyboard) across **iPad / iPhone (`.ipa`)**, **Android (`.apk`)**, and **Windows (`.exe`)**.

---

## Core Tekken 8 Mechanics Implemented
- **60Hz Deterministic Combat Engine** with startup / active / recovery frames and hitstop.
- **4-Limb Combat System (`1` LP, `2` RP, `3` LK, `4` RK)** + dial-a-combo strings, launchers, counter-hit launchers, high/mid/low guard, and high-crush / low-crush interactions.
- **True 3D Sidestepping** around the opponent — linear attacks whiff past sidesteps while blue-trail **Homing** moves track both ways.
- **Heat System** (once per round, 10s timer that pauses on offense):
  - **Heat Burst (`R1`)** — Armored mid burst to enter Heat.
  - **Heat Engagers** — Signature moves that auto-enter Heat and dash in for heavy frame advantage.
  - **Chip Damage** on blocked attacks while in Heat.
  - **Heat Smash (`R1` while in Heat)** — Cinematic high-damage finisher.
- **Recoverable Health (White Gauge)** — Combo & chip damage leaves a white bar that you heal back only by attacking or forcing blocks.
- **Rage & Rage Art** — Below 25% HP, fighters ignite in crimson Rage (`+15%` attack) and unlock an armored **Rage Art (`R2`)** with cinematic camera zoom.
- **Tornado (`T!`) Juggles** — Once per combo, Tornado moves corkscrew airborne opponents for extended dash-in juggles.
- **Wall Bounds & Wall Splat** — Driving an opponent into the Neo-Shibuya arena rail triggers Wall Splat sparks, bonus damage, and wall-combo stun.
- **Command Throws & Throw Breaks** — Break throws during the break window using `1`, `2`, or `1+2`.

---

## Playable Roster (4 Martial Arts Archetypes)
1. **KAZUO** (*Mishima Fighting Karate*) — Electric Wind God Fist (`d,df+2` / `f+2`), Spinning Demon Hellsweep (`d,df+4` / `db+4`), Flash Punch (`1,1,2`), Left Splits Kick (`f,f+3`), Demon Paw (`f,f+2`).
2. **REN** (*Traditional Karate & Mishima*) — Electric Wind Hook Fist (`d,df+2` / `f+2`), Long-Range Front Kick (`f+4` CH launcher), Kazama Rush (`2,1,4`), Scourge (`d+2`), Demon Paw (`f,f+2`).
3. **JAGUAR** (*Pro Wrestling & Lucha Libre*) — Giant Swing (`L1` / `1+3`), Shining Wizard (`f+L1` / `2+4`), Tombstone Piledriver (`d+L1`), Big Boot (`f+4`), Atlas Hammer Tornado (`df+2,1`), Hop Knee (`f,f+3`).
4. **DRAKE** (*Jeet Kune Do / Martial Arts*) — Junkyard Kick (`4,3,4`), Dragon's Tail (`db+4`), Somersault Flip Kick (`u+4` / `d+2`), Flying Dragon Kick (`f,f+3`), Dragon Hammer (`f+2`), JKD Flurry (`1,2,3`).

---

## Local Multiplayer & Controls
The game automatically detects Bluetooth/USB controllers (PlayStation DualSense/DS4, Xbox, Switch Pro, MFi):
- **2 Controllers Connected:** Controller 1 = Player 1, Controller 2 = Player 2.
- **1 Controller Connected (2P Versus):** Controller 1 = Player 1, **On-Screen Touch** = Player 2 (tap **SWAP P1 ↔ P2** in the menu or pause screen at any time!).
- **0 Controllers (Mobile/iPad):** On-screen Touch vs CPU, or Dual-Side Touch in 2P Versus.
- **0 Controllers (Windows):** P1 = `WASD` + `U/I/J/K` (`O` Throw, `L` Armor, `H` Heat, `Y` Rage, `Q/E` Sidestep) | P2 = `Arrow Keys` + `Numpad 4/5/1/2` (`6` Throw, `3` Armor, `7` Heat, `8` Rage, `9/0` Sidestep).

### Controller Mapping (PlayStation / Xbox)
| Action | PlayStation | Xbox |
|---|---|---|
| `1` Left Punch | Square | X |
| `2` Right Punch | Triangle | Y |
| `3` Left Kick | Cross | A |
| `4` Right Kick | Circle | B |
| Throw / Command Grab | L1 | LB |
| Power Crush (Armor) | L2 | LT |
| Heat Burst / Heat Smash | R1 | RB |
| Rage Art (Below 25% HP) | R2 | RT |
| 3D Sidestep | Tap ↑ / Right Stick ↑↓ | Tap ↑ / Right Stick ↑↓ |
| Pause & Move List | Options / Start | Menu / Start |

---

## How to Build for iOS (`.ipa`), Android (`.apk`), and Windows (`.exe`)

### Option 1: Automatic Cloud Build for ALL 3 Platforms (Recommended — No Mac Needed!)
1. Push this folder to a GitHub repository (`main` branch).
2. Open the **Actions** tab on GitHub and wait for **`Build Iron Fist 8 (Windows, Android, iOS)`** to finish.
3. Download all three ready-to-use artifacts from the workflow run:
   - **`IronFist8-iOS-IPA`** → `IronFist8.ipa` (sideload onto iPad/iPhone via **Sideloadly**, **AltStore**, **SideStore**, or **TrollStore**).
   - **`IronFist8-Android-APK`** → `IronFist8.apk` (install directly on any Android phone/tablet).
   - **`IronFist8-Windows`** → `IronFist8.exe` (run directly on Windows 10/11).

### Option 2: Run Instantly on Windows Right Now
1. Download the free portable **Godot 4.3 Standard** `.exe` from [godotengine.org](https://godotengine.org/download/windows/).
2. Click **Import**, select `project.godot` in this folder, and press **F5** to play immediately!
