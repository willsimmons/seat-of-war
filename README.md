# Seat of War (1861–1865) — Godot 4 Edition

A historical American Civil War grand strategy and multi-day tactical game built natively in **Godot 4.4 (GDScript 2.0)** — inspired by **KOEI's *Liberty or Death*** and presented on real public-domain **Library of Congress** Civil War maps with **Ken Burns documentary camera sweeps** and **sepia-toned *Valkyria Chronicles* sketchbook portraits**.

## Key Features (v0.2)

- **Real Library of Congress Cartography Everywhere**:
  - **Grand Theater**: J.H. Colton's authentic 1861 *Map of the Southern States* (`LOC 99447012`) calibrated to **50 historical military districts** and **109 rail, river, road, and coastal sea links**, with an instant **`Plate: LOC 1861 / Vector`** toggle to compare against the procedural copperplate survey.
  - **6 Biome-Matched LOC / NARA Battlefield Surveys**: Gettysburg (`LOC lva0000067`), Manassas (`LOC lva0000007`), Charleston Harbor (`LOC 99448833`), Siege of Vicksburg (`LOC 99447212`), Chickamauga Relief Map (`LOC 200862826`), and Field of Shiloh (`NARA 137930174`).
- **23 Sepia *Valkyria Chronicles* Sketchbook Portraits**: Hand-inked sepia watercolor portraits adapted from Library of Congress Civil War photography for all **21 historical generals** (Scott, McClellan, Grant, Sherman, Meade, Thomas, Sheridan, Farragut, Lyon, Buford, Lee, Jackson, Longstreet, Stuart, Beauregard, A.S. Johnston, J.E. Johnston, Forrest, Pemberton, Price, Bragg) plus **President Abraham Lincoln** and **President Jefferson Davis**.
- **KOEI *Liberty or Death* Grand Strategy Loop**:
  - Monthly War Department orders: Recruit Infantry/Cavalry/Artillery/Sharpshooters, Drill, Fortify (Levels 1–3), Martial Parades, Muster Independent State Militia, Scout Telegraph, Partisan Rail Raids, Corps Transfers, and Delegate Autonomous AI Commanders.
  - Quarterly **Congress & Cabinet Sessions** with confidence votes, censure warnings, war bond drives, blockade tightening, and foreign recognition diplomacy.
  - Signature historical **Commander Traits** affecting both strategic campaigns and field combat.
- **Multi-Day Tactical Hex Battles (Days 1–3)**:
  - Gettysburg/Shiloh-style 3-day engagements cycling through **Morning, Midday, Afternoon, and Dusk**, separated by **Nightfall Bivouac** (morale recovery, hasty breastworks, fresh Commander Orders, and **Day-2 Flanking Corps reinforcements**).
  - **Unit Formations** (`Line`, `Column`, `Skirmish`, `Entrenched`) with live counter badges (`L/C/S/E`).
  - **Commander Cut-In Orders**: Once per battle day, unleash a dramatic sepia portrait Cut-In (*Unconditional Surrender!*, *Audacity!*, *Foot Cavalry!*, *Rock of Chickamauga!*, *Damn the Torpedoes!*).
- **100% Offline & Self-Contained**: Bundled LOC plates, portraits, `LiberationSerif` typography, GLSL documentary vignette shader, procedural WebAudio/PCM fife-and-drum/cannon audio (`PeriodAudio.gd`), and native `user://saves/` campaign persistence.

## Running & Testing

1. Open `project.godot` in **Godot 4.4+** and press **F5** to play.
2. Run the automated headless verification suite (45 assertions):
   ```bash
   godot4 --headless --path . --script res://tests/run_tests.gd
   ```

## Design Documentation
See [`docs/GAME_DESIGN_DOCUMENT.md`](docs/GAME_DESIGN_DOCUMENT.md) for the full architectural roadmap and historical systems specification.
