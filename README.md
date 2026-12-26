# Seat of War (1861–1865) — Godot 4 Edition

A historical American Civil War grand strategy and multi-day tactical game built natively in **Godot 4.4 (GDScript 2.0)** — inspired by **KOEI's *Liberty or Death*** and presented on real public-domain **Library of Congress** Civil War maps with **Ken Burns documentary camera sweeps** and **sepia-toned *Valkyria Chronicles* sketchbook portraits**.

## Key Features (v0.3)

- **4 Playable Historical Start Dates**: Jump into **April 1861 (Fort Sumter)**, **September 1862 (Antietam)**, **July 1863 (Gettysburg & Vicksburg)**, or **May 1864 (Overland & Atlanta)** — each with historically calibrated front lines, commander placements, blockade/recognition levels, and tailored Ken Burns opening dispatches.
- **Real Library of Congress Cartography Everywhere**:
  - **Grand Theater**: J.H. Colton's authentic 1861 *Map of the Southern States* (`LOC 99447012`) calibrated to **50 historical military districts** and **109 rail, river, road, and coastal sea links**, with an instant **`Plate: LOC 1861 / Vector`** toggle.
  - **6 Biome-Matched LOC / NARA Battlefield Surveys**: Gettysburg (`LOC lva0000067`), Manassas (`LOC lva0000007`), Charleston Harbor (`LOC 99448833`), Siege of Vicksburg (`LOC 99447212`), Chickamauga Relief Map (`LOC 200862826`), and Field of Shiloh (`NARA 137930174`).
- **Real Supply-Line Logistics (BFS Depot Network)**: Supply flows dynamically from capitals and arsenals (`◆` depots) across friendly intact railroads, rivers, and unblocked sea lanes. Encircled pockets or severed rail junctions trigger amber `!` Cut-Off warnings, block regular recruitment, and inflict monthly siege supply & morale attrition.
- **War Department Generals Roster & 23 Sepia *Valkyria Chronicles* Portraits**: View all friendly generals in the **Generals** tab with their sepia sketchbook portraits and historical traits — locate their HQ, reassign unacted officers by rail (`$25k`), or secure Senate promotions (`$120k`) up to Lt. Gen. Includes **Abraham Lincoln** and **Jefferson Davis** for Congress councils.
- **KOEI *Liberty or Death* Grand Strategy & Historical Chronicle**: Monthly district orders, quarterly Congress confidence votes, partisan rail raids, autonomous AI commanders, and 1861–1864 historical events including the Emancipation Proclamation, Gettysburg Address, and **1864 Presidential Election**.
- **Multi-Day Tactical Hex Battles (Days 1–3)**: Morning/Midday/Afternoon/Dusk phases, Nightfall Bivouac, Day-2 Flanking Corps reinforcements, Unit Formations (`Line`, `Column`, `Skirmish`, `Entrenched`), and once-per-day **Commander Cut-In Orders**.

## Running & Testing

1. Open `project.godot` in **Godot 4.4+** and press **F5** to play.
2. Run the automated headless verification suite (52 assertions):
   ```bash
   godot4 --headless --path . --script res://tests/run_tests.gd
   ```

## Design Documentation
See [`docs/GAME_DESIGN_DOCUMENT.md`](docs/GAME_DESIGN_DOCUMENT.md) for the full architectural roadmap and historical systems specification.
