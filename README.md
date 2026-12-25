# Seat of War (1861–1865) — Godot 4 Edition

A **KOEI *Liberty or Death*-inspired** American Civil War grand strategy and tactical desktop game built natively in **Godot 4 (GDScript 2.0)**, featuring **100% offline procedural Library of Congress-style engraved cartography** and **Ken Burns documentary dispatches**.

## Key Features

- **Procedural Library of Congress Engraved Cartography (`scripts/EngravedMap.gd`)**:
  - Offline procedural copperplate rendering inspired by J.H. Colton's 1862 *Seat of War* plates—aged cotton-rag parchment `ImageTexture` with grain, foxing speckles, and 12-panel pocket-map fold creases, layered with crisp vector concentric coastline wave hatching, Appalachian hachure mountain ridges, double-bank rivers, hand-tinted watercolor political washes, railroad cross-ties, degree neatline frame, 16-point compass rose, and title cartouche.
- **Ken Burns Documentary Dispatches (`scenes/Main.gd` + `EngravedMap.gd`)**:
  - Stately `Camera2D` pan-and-zoom glides across the engraved map framed by cinema letterbox bars, animated curved India-ink campaign arrows, period War Department telegraph prose, quotations, and synthesized parlor fiddle/bugle/telegraph audio.
- **KOEI *Liberty or Death* Grand Strategy Loop (`scripts/Simulation.gd`, `scripts/GameData.gd`)**:
  - **22 Historical Military Districts** across the Eastern, Border, Western, Deep South, and Mississippi theaters.
  - **Quarterly Congress & Cabinet Council**: Every January, April, July, and October, Congress votes on War Appropriations, Commander-in-Chief Confidence (two censures relieve you of command), and Strategic War Directives.
  - **21 Historical Commanders** (Grant, Sherman, McClellan, Meade, Thomas, Sheridan, Farragut, Lee, Jackson, Longstreet, Stuart, Beauregard, Forrest, Johnston, and more) with procedural 19th-century daguerreotype portraits (`scripts/PortraitControl.gd`), KOEI stats (`LDR`, `TAC`, `LOG`, `POL`), and **Autonomous AI Theater Delegation**.
  - **Fluctuating Blockade Markets & State Militias**: Union Anaconda Blockade drives up Confederate supply prices; independent State Militias operate locally until mustered into regular regiments by a senior general.
- **Topographical Engineers Tactical Hex Battles (`scripts/TacticalEngine.gd`, `scripts/BattleMapView.gd`)**:
  - 12×8 field-engineer hex battlefields with Infantry, Cavalry, Artillery, Sharpshooters, Flank Relief Columns (Turn 3), flanking bonuses, weather effects, and Ironclad Gunboat Barrages—or delegate battles to your field commander.
- **Offline Procedural Period Audio (`scripts/PeriodAudio.gd`)**:
  - Pure GDScript `AudioStreamWAV` synthesis for telegraph clicks, marching snare rolls, cavalry bugle calls, cannonades, musket volleys, and parlor fiddle chords.
- **Native Godot Persistence**: Saves and loads campaign archives directly in `user://saves/`.

## Opening & Running in Godot 4

1. Open **Godot 4.4+** (uses `GL Compatibility` renderer for broad cross-platform support on macOS, Windows, and Linux).
2. Click **Import** and select `project.godot` in this repository.
3. Press **F5** (Play Project) to launch `res://scenes/Main.tscn`.

## Running the Headless Automated Test Suite

```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
