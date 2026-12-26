# SEAT OF WAR (1861–1865) — Game Design Document

> **High Concept:** *KOEI's Liberty or Death* reborn for the American Civil War — pairing deep grand-strategic logistics, political survival before Congress, and tactical hex battles with **Library of Congress copperplate cartography**, **Ken Burns documentary camera choreography**, and **sepia-toned *Valkyria Chronicles* sketchbook portraits**.
>
> **Engine:** Godot 4.4+ (GDScript 2.0, `GL Compatibility`) · **Repository:** `willsimmons/seat-of-war` · **Status:** Playable v0.5 Complete (Army Banners, Commander Battle Honors & XP, Live Hover Combat Odds, Theater Bookmarks, Battle Hotkeys, Ironclad Naval Battles, Ken Burns War Chronicle Replay, 4 Scenarios, 50 Districts, 7 Real LOC Maps, 23 Sepia Portraits)

---

## 1. Creative Vision & Pillars

*Seat of War* is a historical grand strategy and tactical wargame that treats the American Civil War not as a spreadsheet or an arcade RTS, but as a **living 1860s War Department atlas and documentary chronicle**.

### Four Design Pillars

1. **The Commander-in-Chief's Burden (*Liberty or Death* DNA)**
   You are not an omnipotent god-king. You answer every quarter to **Congress, the President, the Cabinet, and the Press**. Brilliant victories earn appropriations and public confidence; bloody stalemates bring censure, slashed budgets, political interference, and relief from command.
2. **The Map *Is* the Documentary (Library of Congress × Ken Burns)**
   Every strategic decision unfolds on a tactile 19th-century copperplate map inspired by **J.H. Colton**, **Casimir Bohn**, **John Bachmann**, and **Jedediah Hotchkiss** — with fold creases, hachure ridges, cross-tie railroads, hand-tinted watercolor fronts, and animated India-ink campaign arrows. Major moments transition seamlessly into slow, letterboxed Ken Burns camera sweeps with period dispatches and primary-source quotes.
3. **Human Faces of Command (*Valkyria Chronicles* Sepia Sketchbook)**
   Every general, admiral, and cabinet secretary is rendered in monochrome warm-sepia watercolor, expressive ink lineart, and diagonal graphite cross-hatching adapted from authentic **Library of Congress Civil War glass plates**. Commanders carry real strengths, blind spots, political clout, rivalries, and fatigue — and can be delegated autonomous theater control.
4. **Logistics, Geography & Friction Win Wars**
   Rivers, railroads, coastal blockades, winter mud, forage, and State Militias matter as much as musket count. Cutting a single rail trestle or river bluff at Vicksburg can starve an entire field army.

---

## 2. Core Gameplay Loop

```mermaid
flowchart TD
    A["Campaign Start / Season Turn"] --> B{"Quarter Start? (Jan/Apr/Jul/Oct)"}
    B -- "Yes" --> C["Quarterly Congress & Cabinet Council"]
    C --> C1["Confidence Vote & Censure Check"]
    C1 --> C2["War Appropriations & Strategic Directive"]
    C2 --> D["Monthly Strategic Phase"]
    B -- "No" --> D
    D --> D1["District Orders: Recruit, Drill, Fortify, Parade"]
    D --> D2["Quartermaster: Supplies, Cannons, Gunboats, Rails"]
    D --> D3["Operations: Invade, Transfer, Partisan Raid, Scout, Muster Militia"]
    D --> D4["Command Delegation: Autonomous AI Generals & Naval Orders"]
    D3 --> E{"Battle Triggered?"}
    E -- "Yes" --> F["Ken Burns Battle Prelude & Field Council"]
    F --> G["Tactical Hex Battle (Direct Command or Delegate)"]
    G --> H["After-Action Dispatch, Casualties, Approval & Territory Shift"]
    H --> D
    E -- "No" --> I["End Month: Autonomous Corps, Enemy AI, Blockade, Weather & Attrition"]
    I --> J{"Victory / Defeat / 1865 End?"}
    J -- "No" --> A
    J -- "Yes" --> K["Historical Epilogue & Campaign Chronicle"]
```

---

## 3. Current Vertical Slice (v0.1) vs. Full Vision (v1.0)

| Pillar / System | Built Today (v0.1 Vertical Slice) | Full Vision (v0.2 → v1.0) |
| :--- | :--- | :--- |
| **Theater Map** | 22 districts, 49 rail/river/road/sea links, procedural LOC copperplate map (`EngravedMap.gd`) | 45–60 counties/districts, detailed Chesapeake/Mississippi/Shenandoah topography, seasonal winter snow/mud watercolor shaders, real high-res LOC archival map toggle |
| **Commanders** | 21 historical generals with sepia *Valkyria Chronicles* portraits, 4 stats (`LDR/TAC/LOG/POL`), specialty, autonomous AI toggle | 65+ generals, admirals, governors & cabinet figures; signature traits (*"The Slows"*, *"Foot Cavalry"*, *"Rock of Chickamauga"*); Corps/Army hierarchy; rivalries, capture, prisoner exchange & battlefield death |
| **Politics & Congress** | Quarterly Congress budget vote, Confidence/Censure (2 censures = ouster), 3 War Directives per faction | Full Cabinet & Senate factions (Radical Republicans, Peace Democrats, States' Rights Governors), **1864 Presidential Election**, Emancipation & USCT, Foreign Intervention crisis track (Britain/France) |
| **Logistics & Economy** | District supplies, fluctuating blockade market index (70–200%), rail sabotage & repair, ironclad gunboats | Full **supply-line graph tracing** back to depots/ports, rolling stock & telegraph delay, War Bonds / Greenbacks / Confederate hyperinflation, Sherman-style foraging & chevauchée |
| **Militia & Partisans** | Autonomous State Militia growth & senior-general absorption | Independent guerrilla bands (Mosby, Quantrill, Unionist East TN bushwhackers), Border State martial law, State Governors withholding militia unless appeased |
| **Tactical Battles** | 12×8 Topographical Engineers hex grid, 4 branches, terrain, flanking, weather, Turn 3 flank relief, Ironclad Gunboat Barrage | Multi-day historic battles (Day 1–3 Gettysburg/Shiloh arcs), elevation & Line-of-Sight, formations (Line/Column/Skirmish/Entrench), ammo wagons, courier order delay, commander cut-in orders, pontoon bridges & siege parallels |
| **Documentary & Audio** | Ken Burns letterbox dispatches, animated ink arrows, synthesized Web/WAV telegraph, snare, bugle, cannon, volley, fiddle | Full Campaign Chronicle replay ("Ken Burns Documentary Mode" watching your entire war unfold), primary-source letters from soldiers & newspapers, adaptive period chamber strings/fife/banjo soundtrack |
| **Modes & Scenarios** | 1861 Grand Campaign (USA or CSA), native `user://saves/` | 4 Historical Starting Years (1861, 1862, 1863, 1864), Historic Battle Skirmishes, 2P Hotseat/PBEM, KOEI **Zero-Player AI-vs-AI Documentary Spectator Mode**, JSON Modding |

---

## 4. Strategic Layer Design (Deep Systems)

### 4.1 Politics, Congress & The Home Front

In *Liberty or Death*, you could win battles and still lose the war if Congress lost faith or cut your funding. *Seat of War* elevates this into an asymmetric political duel:

- **Union Political Arena (Washington, D.C.)**
  - **Joint Committee on the Conduct of the War:** Demands offensive action in Virginia; penalizes passive "sit-in-camp" turns even if you are winning in the West.
  - **Emancipation & USCT Track:** Issuing the Emancipation Proclamation (requiring a major Eastern victory or high approval) permanently drops Confederate Foreign Recognition hopes, unlocks **United States Colored Troops** regiments (boosting manpower and morale), but temporarily spikes Border State unrest and Copperhead dissent in Ohio/New York.
  - **The Election of November 1864:** If the war drags into autumn 1864, Lincoln faces a Peace-platform challenger (e.g., McClellan). Holding Atlanta, Mobile, or Shenandoah keeps the war effort alive; stalemate risks a negotiated armistice defeat.
- **Confederate Political Arena (Richmond)**
  - **King Cotton & European Recognition (0–100%):** Driven by winning major victories on Northern soil (Maryland/Pennsylvania/Kentucky), breaking the blockade, and avoiding diplomatic blunders. Reaching 100% triggers British/French naval intervention and victory.
  - **States' Rights Governors:** Governors of Georgia, North Carolina, and Texas fiercely guard local State Militia and supplies. Issuing harsh Conscription or Impressment decrees raises short-term men but erodes district support and causes governors to withhold militia.
  - **Inflation & Speculation:** As the Union Anaconda Blockade tightens, Confederate paper money depreciates—driving district Market Indices from 100% toward 250%+ unless blockade runners at Wilmington, Charleston, or Mobile stay open.

### 4.2 Supply Lines, Railroads & The Anaconda Plan

Rather than abstract mana, logistics drive operational strategy:

```mermaid
flowchart LR
    Depot["Arsenal / Port Depot (New York, Cairo, Richmond, Atlanta)"] -->|"Intact Railroad"| Hub["Forward Railhead (Manassas, Nashville)"]
    Hub -->|"Wagon Train (1-2 Districts)"| Army["Field Army"]
    Raider["Cavalry / Partisan Raid"] -.->|"Cuts Trestle"| Hub
    Blockade["Union Anaconda Blockade"] -.->|"Squeezes Market Price"| Port["Confederate Port (Wilmington, Mobile)"]
    Flotilla["River Ironclad Flotilla"] -->|"Controls River Artery"| Army
```

- **Supply Network Tracing (v0.3):** Every turn, armies trace supply back along friendly railroads, navigable rivers, and roads to a Depot. Cut off an army (like Grant encircling Pemberton at Vicksburg) and it suffers rapid morale collapse and siege attrition.
- **Railroad Capacity:** Moving a corps by intact railroad takes 1 turn with minimal fatigue; marching overland through mud or mountains incurs heavy fatigue and leaves artillery lagging behind.
- **Foraging & Scorched Earth:** Armies can toggle *Live Off the Land* (Sherman's March to the Sea) — sustaining troops deep inside enemy territory without a rail line, while permanently wrecking enemy industry and collapsing local enemy morale at the cost of hostile occupation support.

### 4.3 Command Hierarchy, Traits & Autonomous Delegation

Inspired directly by KOEI's officer-centric simulation:

- **Command Structure (v0.3+):** Promote officers from Brigade → Corps → Army Commander. Over-promoting a politically connected weak general (e.g. Benjamin Butler, Leonidas Polk) appeases Congress/Governors while hurting battlefield execution; relieving a beloved general (e.g. McClellan or Joe Johnston) risks a sharp drop in troop morale and political backlash!
- **Signature Historical Traits (Examples):**
  - **Ulysses S. Grant — *Unconditional Surrender*:** Zero hesitation on assaults; ignores minor weather penalties; extra morale recovery after bloody stalemates.
  - **Robert E. Lee — *Audacity*:** Major tactical flanking & defense bonuses in Virginia; rallies wavering brigades within 2 hexes.
  - **Thomas "Stonewall" Jackson — *Foot Cavalry*:** Infantry brigades under Jackson gain +1 tactical movement hex and ambush bonuses in valley/mountain biomes.
  - **George B. McClellan — *The Young Napoleon*:** +50% Drill & Organization speed, +25% Fortification efficiency, but suffers *"The Slows"* (higher chance of caution/hesitation when invading).
  - **William T. Sherman — *Hard War*:** Doubled rail/industry destruction during raids and marches; excels at deep logistics without depots.
  - **Nathan Bedford Forrest — *First with the Most*:** Devastating partisan raids and cavalry shock charges; lower Congress politics rating.
  - **George H. Thomas — *Rock of Chickamauga*:** Units under Thomas never rout while holding hills or earthworks.
- **KOEI Autonomous Theater Delegation:** Already prototyped in v0.1, expanded in v0.3 with explicit **Theater Directives** (*Hold Defensive Line*, *Advance on Key City*, *Raid Enemy Rails*, *Train & Fortify*) so you can command Virginia directly while delegating the Mississippi to Grant or Sherman.

---

## 5. Tactical Battlefield Design (Topographical Engineers Hex Combat)

When armies clash, the view zooms from the Continental *Seat of War* plate onto a hand-drawn **Topographical Engineers Field Survey** (inspired by Jedediah Hotchkiss's watercolor battle sketches).

### 5.1 Unit Branches & Combined Arms

| Branch | Tactical Role | Terrain Affinity | Special Orders (v0.3+) |
| :--- | :--- | :--- | :--- |
| **Infantry Brigade** | Backbone of the line; seizes forts & towns | Balanced; excels in earthworks & stone walls | *Volley Fire*, *Fix Bayonets (Charge)*, *Dig Breastworks* |
| **Cavalry Squadron** | Flanking, scouting, rear-area raids | Excels on open plains; penalized in woods/forts | *Dismount & Hold Ridge (Buford)*, *Sabre Charge*, *Raid Supply Wagon* |
| **Artillery Battery** | Long-range shelling (4–5 hexes), counter-battery | Dominant on Hills & Ridges; slow in mud | *Canister Shot (devastating at range 1)*, *Counter-Battery*, *Limber/Unlimber* |
| **Sharpshooters / Partisans** | Skirmishing, officer sniping, forest ambush | Moves freely through woods, swamps & ridges | *Skirmish Screen*, *Target Officers (-Morale)*, *Burn Bridge* |
| **Engineers (v0.3)** | Siege warfare & river crossings | Bridges, rivers, forts | *Lay Pontoon Bridge*, *Sap Earthworks*, *Construct Redoubt* |
| **Ironclad Gunboats** | Off-map / river-hex heavy mortar bombardment | Coastal & riverine battlefields | *River Barrage*, *Run Past Batteries* |

### 5.2 Tactical Depth Roadmap (v0.3 → v0.6)

- **Multi-Day Historic Battles:** Major clashes between 25,000+ man armies span up to **3 Days** (Morning / Afternoon / Dusk phases). At nightfall, armies can entrench, redistribute ammunition, bring up fresh Corps from adjacent districts, or withdraw under darkness.
- **Line-of-Sight & Elevation Contours:** Contour rings on hills grant vision over woods and extended artillery arcs; ridges block fire behind reverse slopes.
- **Command & Control Friction (Optional Realism Mode):** Generals project a Command Radius on the hex map. Brigades outside the radius suffer order-delay penalties until a mounted staff courier rides out — making commander positioning on the field genuinely tense!
- ***Valkyria Chronicles*-Style Commander Orders:** Once per battle day, a commanding general can trigger a dramatic sepia sketchbook portrait cut-in to issue a signature order (*"Hold Little Round Top!"*, *"All-Out Flank March!"*, *"Double Canister!"*).

---

## 6. Art, Cartography & Audio Direction

### 6.1 The Three-Layer Aesthetic

1. **Copperplate & Watercolor Cartography (Godot 4 `EngravedMap.gd` + Shaders)**
   - **v0.1:** Procedural cotton-rag parchment, fold creases, concentric ocean ripples, Appalachian hachures, double-stroke rivers, watercolor political washes, cross-tie railroads, degree neatline, compass rose, title cartouche.
   - **v0.2–v0.4 Upgrades:**
     - Custom **GLSL CANVAS Paper-Edge Shader** so watercolor washes organically bleed along county borders and soften screen edges like *Valkyria Chronicles*!
     - Authentic **state boundary dotted/dashed engraved lines** and **hand-lettered historical serif fonts** (e.g. bundled open-license *IM Fell English* / *EB Garamond* / *Libre Baskerville* TTFs in `res://assets/fonts/`).
     - **Seasonal Map Transformation:** Lush pale sage/vellum in Spring/Summer, russet ochre in Autumn, frost-washed steel parchment in Winter.
     - Optional **Archival Overlay Mode** allowing players to toggle genuine bundled public-domain Library of Congress Colton/Bohn maps underneath the interactive rail & army markers.

2. **Sepia *Valkyria Chronicles* Portraits (`assets/portraits/*.png`)**
   - All 21 launch generals are adapted from real public-domain **Library of Congress** plates into warm monochrome sepia watercolor + walnut-ink linework + diagonal pencil cross-hatching.
   - **Next Steps:**
     - Upgrade the 7 filtered Confederate plates (`beauregard`, `as_johnston`, `je_johnston`, `forrest`, `pemberton`, `price`, `bragg`) to full AI hand-inked parity with Grant, Sherman, Lee, and Jackson.
     - Add political leaders (**Abraham Lincoln**, **Jefferson Davis**, **Edwin Stanton**, **William Seward**, **Judah P. Benjamin**, **Thaddeus Stevens**) for Congress & Cabinet cutscenes!
     - Add **battle-worn / wounded portrait overlays** and full-height sketchbook dialogue busts for dramatic dispatches.

3. **Ken Burns Documentary Engine & Soundscape**
   - Smooth `Camera2D` ease-in-out pans across battle fronts paired with animated India-ink troop arrows, glowing telegraph wires, and authentic 1861–1865 primary-source excerpts.
   - **End-of-War Documentary Replay (v0.8):** Watch your entire 1861–1865 campaign play back automatically in 90 seconds as a Ken Burns mini-documentary showing borders shifting, major battles flaring with crossed sabers, and casualty totals tallying!
   - **Audio Evolution:** Expand `PeriodAudio.gd` with layered procedural/recorded period instrumentation — solo fiddle (Ashokan-style), fife & field drum cadences, distant rolling thunder of artillery, brass bugle calls, and quiet rain/telegraph ambience in the War Room.

---

## 7. Godot 4 Technical Architecture

```mermaid
flowchart TB
    subgraph Presentation["Presentation & UI Layer (Godot 4)"]
        Main["scenes/Main.gd (War Room Controller)"]
        Map["scripts/EngravedMap.gd (Node2D + Camera2D + Ken Burns)"]
        BattleUI["scripts/BattleMapView.gd (Hex Canvas + Smoke FX)"]
        Portrait["scripts/PortraitControl.gd (Sepia Portrait Cache)"]
        Audio["scripts/PeriodAudio.gd (Procedural WAV / Music)"]
        Theme["scripts/ThemeBuilder.gd + GLSL Parchment Shaders"]
    end

    subgraph Simulation["Pure Simulation Core (Headless-Testable)"]
        Data["scripts/GameData.gd / JSON Scenario Packs"]
        Sim["scripts/Simulation.gd (Economy, Congress, Supply, AI)"]
        Tac["scripts/TacticalEngine.gd (Hex Rules, LOS, Combat AI)"]
    end

    subgraph Persistence["Persistence & Tooling"]
        Saves["user://saves/*.json (Campaign & Replay History)"]
        Tests["tests/run_tests.gd (godot4 --headless CI Suite)"]
    end

    Main --> Map
    Main --> BattleUI
    Main --> Portrait
    Main --> Audio
    Main --> Sim
    Main --> Tac
    Sim --> Data
    Sim --> Saves
    Tac --> Sim
    Tests --> Sim
    Tests --> Tac
    Tests --> Main
```

### Architectural Principles
- **Headless-First Simulation:** `Simulation.gd` and `TacticalEngine.gd` have zero UI dependencies, enabling instant CI verification via `godot4 --headless --script res://tests/run_tests.gd` (already running 34/34 assertions in <1 second!).
- **Data-Driven Scenarios & Modding (v0.4):** Migrate hardcoded dictionaries in `GameData.gd` into versioned JSON packs under `res://data/scenarios/` (`1861_call_to_arms.json`, `1862_peninsula.json`, `1863_high_water.json`, `1864_overland.json`) so players can easily create custom Civil War or Mexican-American / Revolutionary War scenarios.
- **Cross-Platform Desktop Exports:** Configured on Godot 4 `GL Compatibility` for lightweight, zero-dependency exports to **macOS (.app)**, **Windows (.exe)**, **Linux (AppImage)**, and optionally **Web (HTML5/WASM)**.

---

## 8. Phased Development Roadmap

```mermaid
flowchart LR
    V1["v0.1 DONE\nPlayable Vertical Slice\n22 Districts · 21 Portraits\nCongress · Hex Battles"] --> V2["v0.2\nVisual & Audio Polish\nPeriod Fonts · CANVAS Shader\nUpgrade Last 7 Portraits · Cabinet Busts"]
    V2 --> V3["v0.3\nLogistics & Officer Depth\nSupply Line Graph · Officer Traits\nTheater Directives · Multi-Armies"]
    V3 --> V4["v0.4\nPolitics & Scenarios\n1864 Election · Emancipation/USCT\n1862 & 1863 Starting Campaigns"]
    V4 --> V5["v0.5\nTactical Mastery\nMulti-Day Battles · Formations\nLOS/Elevation · Commander Cut-Ins"]
    V5 --> V6["v1.0\nComplete Release\n45+ Districts · Ken Burns War Replay\n2P Hotseat · AI Spectator · Exports"]
```

### Detailed Milestone Breakdown

1. **Milestone v0.2 — Museum-Grade Polish (Next Sprint)**
   - Bundle authentic open-license 19th-century serif typography (*IM Fell English* & *EB Garamond*) for map cartouche, state labels, dispatches, and War Ledger.
   - Upgrade the remaining 7 Confederate portraits to full AI hand-inked *Valkyria Chronicles* parity + generate portraits for **Lincoln, Davis, Stanton, Seward, and Benjamin** for Congress sessions.
   - Add a subtle GLSL **CANVAS watercolor paper-grain & vignette shader** over the map and battlefield.
   - Add engraved dotted state borders, richer coastal/river geography, and visual supply/rail icons on the map.
   - Add commander bio tooltips, battle aftermath casualty ledgers, and multi-slot Save/Load manager UI.

2. **Milestone v0.3 — True Logistics & Commander Personality**
   - Implement **Supply Line Graph Tracing** (armies cut off from depots/ports suffer siege attrition and supply icons turn red).
   - Add **20+ Historical Officer Traits** and **Corps-level army splitting/merging** (carry multiple commanders in one field army with distinct Corps bonuses).
   - Expand **Autonomous Delegation** with per-theater orders (*Defend*, *Invade*, *Raid*, *Fortify*).
   - Add **Naval Theater Map Actions** (Blockade Runners, River Flotilla movement down the Mississippi/Tennessee/Cumberland, Coastal Fort bombardments).

3. **Milestone v0.4 — Political Drama & Historical Scenarios**
   - Implement the **Emancipation Proclamation & USCT**, **Border State Unrest**, **States' Rights Governors**, **Confederate Inflation**, and the **1864 Presidential Election**.
   - Move scenario data to modular JSON and ship **1862 (Peninsula & Shiloh)** and **1863 (Gettysburg & Vicksburg)** playable scenarios.
   - Add **Historical Newspaper Broadsides** (*New York Tribune* / *Richmond Enquirer*) reacting to your campaigns each quarter.

4. **Milestone v0.5 — Tactical Battlefield Mastery**
   - **Multi-day battles** with nightfall entrenching and fresh Corps arriving on Day 2.
   - **Unit Formations** (Line, Column, Skirmish, Entrenched), **Elevation & Line-of-Sight**, **Canister Shot**, **Engineer Pontoon Bridges**, and **Valkyria-style Commander Cut-In Orders**.
   - Curated historic battlefield maps for iconic locations (Manassas, Antietam, Gettysburg, Shiloh, Vicksburg, Chickamauga, Atlanta).

5. **Milestone v1.0 — The Complete *Seat of War***
   - Expand map to **45+ districts** (adding Shenandoah subdivisions, Petersburg, Mobile, Savannah/Charleston detail, Red River, Texas, Indian Territory, Kansas/Missouri).
   - **Ken Burns Campaign Chronicle Replay** (automated end-of-war documentary playback of your entire campaign!).
   - **2-Player Hotseat / Pass-and-Play** & **Zero-Player AI-vs-AI Spectator Mode**.
   - Full layered period chamber music & soundscape + packaged macOS, Windows, and Linux builds.

---

## 9. Open Creative Decisions for Next Sprint

Before kicking off **v0.2**, here are the highest-leverage creative calls to make:
1. **Map Granularity:** Stay around **22–30 punchy districts** (fast, KOEI-paced 3–5 hour campaigns) or expand to **45–60 districts** (deep operational maneuvering like *Civil War II*)?
2. **Real LOC Map Plate Toggle:** Bundle 1–2 genuine high-res public-domain Library of Congress *Seat of War* JPEGs (e.g. Colton's 1862 Southern States plate) as an optional background layer, or keep pushing the 100% vector procedural copperplate map further?
3. **Tactical Scale:** Keep tactical battles snappy (10–15 minutes, 12 phases) or lean into multi-day Gettysburg-scale engagements with courier order delays and formations?
