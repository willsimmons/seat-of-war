# Seat of War (1861–1865) — Godot 4 Edition

A historical American Civil War grand strategy and multi-day tactical game built natively in **Godot 4.4 (GDScript 2.0)** — inspired by **KOEI's *Liberty or Death*** and presented on real public-domain **Library of Congress** Civil War maps with **Ken Burns documentary camera sweeps** and **sepia-toned *Valkyria Chronicles* sketchbook portraits**.

## Key Features (v0.5)

- **Ironclad River & Harbor Naval Battles**: Launch **`Ironclad Raid`** actions from coastal or river districts with gunboats — command `USS Monitor`, `USS Carondelet`, `CSS Virginia`, and `CSS Arkansas` across real **LOC Charleston Harbor & Vicksburg** hydrographic charts with torpedo minefields, masonry fort batteries, **Iron Prow Ramming**, live hydrographic hover soundings, and **★ Damn the Torpedoes!** / **★ Hot Shot & Iron Rams!** Naval Cut-In Orders.
- **Ken Burns War Chronicle & Animated Timeline Replay**: Every campaign month captures a live territorial and casualty snapshot. Open **`Chronicle`** from the top bar (or on the Victory screen) to scrub or auto-play your entire war month-by-month across J.H. Colton's 1861 LOC plate.
- **4 Playable Historical Start Dates & Quick-Jump Theater Bookmarks**: **April 1861 (Fort Sumter)**, **September 1862 (Antietam)**, **July 1863 (Gettysburg & Vicksburg)**, and **May 1864 (Overland & Atlanta)** with live front-line map previews plus `East`, `West`, `Miss.`, and `Coast` camera bookmarks.
- **Historical Army Banners, Commander XP & Battle Honors**: Dynamic theater armies (*Army of the Potomac*, *Army of Northern Virginia*, *Army of the Tennessee*, etc.); victorious generals earn **Battle Honors** (e.g., *Victor of Manassas*) and Tactics/Leadership XP while severe defeats risk Wounded-in-Action convalescence.
- **Real Library of Congress Cartography & 23 Sepia *Valkyria Chronicles* Portraits**: J.H. Colton's 1861 *Seat of War* (`50 districts`, `109 links`, `LOC 1861 / Vector` toggle), 6 biome-matched LOC/NARA battlefield surveys, and 23 uniform hand-inked sepia portraits (21 generals + Lincoln & Davis).
- **Real Supply-Line Logistics & War Department Generals Roster**: BFS rail/river/sea depot connectivity (`◆` depots, `!` cut-off siege attrition), plus a **`Generals`** tab for locating officers, rail reassignment (`$25k`), and Senate promotions (`$120k`).
- **Multi-Day Tactical Battles with Live Combat Odds & Hotkeys**: Days 1–3 (`Morning/Midday/Afternoon/Dusk`), Nightfall Bivouac, Day-2 reinforcements, Unit Formations (`1–4` keys), `Tab` brigade cycling, `O` Commander Cut-In Order, `Space` end phase, and live bottom-left **Terrain & Combat Odds Telemetry** on hover.
- **Ready-to-Export Desktop & Web Presets**: Includes [`export_presets.cfg`](export_presets.cfg) (Linux x86_64, Windows Desktop, HTML5 Web) and GitHub Actions CI ([`.github/workflows/build.yml`](.github/workflows/build.yml)).

## Running & Testing

1. Open `project.godot` in **Godot 4.4+** and press **F5** to play (or export via **Project → Export**).
2. Run the automated headless verification suite (68 assertions):
   ```bash
   godot4 --headless --path . --script res://tests/run_tests.gd
   ```

## Design Documentation
See [`docs/GAME_DESIGN_DOCUMENT.md`](docs/GAME_DESIGN_DOCUMENT.md) for the full architectural roadmap and historical systems specification.
