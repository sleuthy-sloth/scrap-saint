# Scrap Saint

## Game Design Document and Production Proposal

**Document version:** 1.0
**Date:** August 22, 2026
**Status:** Design baseline approved for repository publication
**Engine:** Godot 4.x stable
**Initial platform:** macOS on Apple Silicon
**Business model:** Premium, single-player, offline game
**Target campaign length:** 7–9 hours
**Target price:** USD $19.99–$24.99, subject to pre-release market validation

---

## 1. Executive Proposal

### 1.1 High concept

*Scrap Saint* is a real-time isometric salvage roguelite in which every component of an improvised mech is physically installed, powered, damaged, and potentially lost. The player carries an ancient machine-heart across a dying industrial world, rebuilding its body from whatever survives each expedition.

The remaining settlements call machines containing these hearts **Saints**. The Saints are not supernatural, but generations of ritual have grown around technology nobody fully understands. The player is a young Keeper guiding the last unclaimed Saint toward the dormant Crown Engine, an atmospheric machine that may stabilize the wasteland.

### 1.2 Player fantasy

The player is an inventive field engineer, not merely a pilot collecting statistically superior loot. They bolt together an awkward machine from mismatched industrial relics, discover how it moves, compensate for its flaws, and return with stories written directly onto its damaged body.

Every expedition asks the player to choose among safety, generosity, and ambition. Cargo competes with armor and mobility. A rare cooler might strengthen the Saint or restore a settlement's failing water system. Survival matters, but the journey is about what the player builds and whom that construction serves.

### 1.3 Product promise

The finished game will deliver:

- A five-region pilgrimage campaign lasting approximately eight hours.
- A tactile assembly system driven by geometry, mass, power, heat, and damage.
- Real-time combat that rewards engineering and positioning more than reflex speed.
- Semi-procedural expeditions assembled from authored spaces and encounters.
- Persistent, visible part loss without whole-campaign permadeath.
- Settlement choices that alter services, routes, recovery, and the ending.
- A polished native macOS experience built around keyboard, mouse, and trackpad.

### 1.4 Audience and tone

The primary audience enjoys build experimentation, readable action strategy, salvage progression, and melancholy science-fiction worlds. The game teaches mechanical relationships visually and does not require engineering knowledge.

The tone balances loneliness, mechanical wonder, dry humor, and hope. Ruins are colorful and strange rather than uniformly brown or bleak. Violence is directed primarily at autonomous machines and piloted scavenger rigs. The intended content rating is approximately ESRB Teen for fantasy violence and themes of environmental collapse.

---

## 2. Design Pillars

### 2.1 Build what you find

Improvisation matters more than completing one prescribed equipment set. Common parts remain useful because shape, connectors, condition, mass, and local hazards can make an ordinary component ideal for the current build.

### 2.2 The machine has a body

Parts occupy real space. Their position changes balance, protection, firing arcs, heat exposure, and whether a severed connection disables downstream systems. Damage should be visible in the Saint's silhouette before the player reads a number.

### 2.3 Combat rewards engineering

Positioning, route choice, threat recognition, and build preparation are more important than rapid aiming. The game supports deliberate play through target assistance, clear telegraphs, forgiving input buffers, and a limited tactical focus mode.

### 2.4 Loss changes the journey

Destruction removes components, forces new builds, and changes available routes. It does not erase the campaign. Recovery systems make defeat painful but productive.

### 2.5 Wonder amid ruin

The wasteland contains communities, rituals, jokes, wildlife, and beauty. The central question is how old technology should support new life, not whether everything was better before the collapse.

### 2.6 Legible depth

Every build rule must be explainable through overlays, previews, and visible behavior. The design avoids invisible item-score arithmetic, random rarity colors, and large collections of percentage modifiers.

---

## 3. Campaign and Expedition Structure

### 3.1 Campaign shape

The pilgrimage crosses five regions. Each contains two or three standard expeditions, one settlement decision, and one guardian encounter. A first campaign contains 12–15 expeditions and lasts seven to nine hours.

The player travels in a compact workshop crawler called the **Reliquary**. It serves as garage, inventory, fabrication space, route map, and narrative hub. It is upgraded through story milestones rather than freeform base construction.

### 3.2 Expedition rhythm

A standard expedition lasts 25–40 minutes:

1. **Read the route:** Compare hazards, likely salvage, settlement requests, and extraction points.
2. **Build the Saint:** Attach parts, connect power and cooling, balance mass, and choose limited supplies.
3. **Enter the region:** Explore an authored-procedural route containing ruins, threats, survivors, and optional branches.
4. **Adapt in the field:** Reroute power, isolate damage, jettison dead mass, and repair at safe pads.
5. **Choose cargo:** Salvage mass competes with mobility, heat tolerance, and survivability.
6. **Extract or press onward:** Leave with a secure haul or accept deeper risk for rare components and objectives.
7. **Rebuild:** Recover surviving parts, fulfill or refuse requests, fabricate basics, and prepare the next route.

### 3.3 Route map

Each expedition uses a branching route graph. The player sees biome, distance, major hazard, objective type, and one likely salvage family. Exact rooms, enemies, events, and optional caches remain unknown.

Routes converge on an extraction opportunity, but deeper branches may continue past it. Retreat is always a valid strategic decision unless a clearly signaled story event temporarily closes the route.

### 3.4 Defeat and recovery

When the Saint is disabled, its heart ejects into a hardened recovery capsule. The Reliquary retrieves the heart and a portion of the wreckage. Recovery depends on route depth, settlement support, installed recovery equipment, and whether the player secured an extraction beacon.

A typical defeat loses 30–60 percent of carried and installed salvage. The heart, known blueprints, basic fabrication access, and story progression remain. The next expedition includes a discounted recovery route when fictionally appropriate, but the original wreck is not guaranteed to remain intact.

There is no campaign permadeath. If the player lacks enough material for a legal build, the Reliquary fabricates a weak emergency chassis at no scrap cost.

---

## 4. Saint Assembly System

### 4.1 Build model

The Saint is represented as a graph of physical components anchored to a heart chassis. Each component has:

- A 3D footprint and one or more attachment faces.
- Mass, integrity, condition, and salvage value.
- Power generation or consumption.
- Heat generation, capacity, transfer, and safe operating range.
- Structural and utility connectors.
- Armor values and damage behavior.
- Tags used by movement, weapons, tools, and environmental systems.
- A low-poly model, collision representation, audio profile, and destruction states.

Players rotate and snap parts onto compatible faces. Connections form automatically when valid faces meet. The assembly screen continuously previews legality, center of mass, available torque, power margin, heat risk, exposed critical paths, firing arcs, and estimated mobility.

### 4.2 Part families

The launch game targets approximately 80 component definitions across seven families:

| Family | Purpose | Representative parts |
|---|---|---|
| Structure | Shape and attachment capacity | Beams, plates, pivots, outriggers |
| Mobility | Locomotion and terrain handling | Legs, tracks, wheels, stabilizers |
| Power | Energy generation and buffering | Dynamos, cells, flywheels, converters |
| Cooling | Heat storage and transfer | Radiators, pumps, sinks, coolant loops |
| Weapons | Damage and control | Rivet guns, saws, arc lances, mortars |
| Tools | Salvage and traversal | Magnets, cutters, cranes, probes |
| Protection and cargo | Survival and carrying | Armor, shields, bins, recovery beacons |

Parts do not use randomized rarity tiers. A salvaged component has a known model and a condition state: sound, worn, cracked, or unstable. Condition changes reliability and repair cost without replacing understandable base behavior.

### 4.3 Legal build requirements

A build can deploy when:

- The heart chassis is present and structurally supported.
- At least one valid mobility system can bear total mass.
- Continuous structural paths connect every installed component to the heart.
- Startup power demand can be met.
- No components occupy overlapping collision volume.
- The pilot capsule and required extraction beacon are installed.

Cooling can be inadequate and balance can be poor; those are risky design choices rather than build blockers. The interface predicts their consequences before deployment.

### 4.4 Power network

Power travels through structural connectors from generators and buffers to consumers. The player sets three priority bands. When supply drops, low-priority consumers shut down first. Severed connectors can isolate an entire branch.

The heart provides enough emergency power for the pilot capsule, recovery beacon, and slow movement using a minimal supported locomotion system. It cannot operate a combat build by itself.

### 4.5 Heat network

Components generate and absorb heat. Adjacent conductive faces share heat; pumps move it toward sinks and radiators. The game simulates a small component graph rather than continuous fluid dynamics.

High heat reduces efficiency, accelerates condition damage, and can trigger shutdown or fire. Players can vent stored heat for a short recovery at the cost of revealing the Saint and damaging nearby vegetation or civilians.

### 4.6 Mass, balance, and locomotion

Total mass affects acceleration, braking, slope handling, and energy use. Center of mass is projected against the support polygon formed by active mobility parts. Poor balance increases stumble risk under recoil, collision, or sharp turning.

Launch locomotion supports leg assemblies and tracked assemblies. Hybrid builds are allowed if both systems have sufficient support and compatible control. Wheels, hovering, and flight remain outside version 1.0.

### 4.7 Weapons and tools

Weapons have physical firing arcs, recoil, ammunition or power needs, heat, and local control requirements. A weapon blocked by another part cannot fire through it. Tools use the same mounting rules and may double as improvised weapons.

There are no character classes. The build's installed geometry determines whether the Saint behaves as a mobile skirmisher, armored carrier, long-range platform, close-range cutter, or salvage crane.

---

## 5. Exploration and Combat

### 5.1 Movement and camera

The game uses a fixed-orientation isometric camera with bounded zoom and optional camera lead. The Saint moves relative to the camera using keyboard input or point-to-move. Mouse input aims the active weapon group and selects targets or interactables.

The player may define three weapon groups in the workshop. Each group has a shared aim command, but individual weapons respect their own arcs and line of sight.

### 5.2 Combat pace

Combat is real time, deliberate, and strongly telegraphed. Enemies expose attack direction, charge state, and likely target area. The player wins by controlling range, protecting vulnerable sides, using terrain, and managing heat and power.

**Focus Mode** slows the simulation to 25 percent while the player is not firing. It allows inspection of damaged branches, target selection, power-priority changes, and tactical commands. Focus drains a meter that refills during normal-speed movement and at safe pads. An accessibility option expands the meter substantially.

### 5.3 Damage

Projectiles, collisions, heat, electricity, and environmental hazards apply damage to physical components. Armor protects what it actually covers. Penetrating hits may damage attached parts behind the first impact.

At zero integrity, a component becomes disabled, detached, or explosively destroyed according to its definition. Detached components remain as salvage when conditions permit. Cascading failure is possible but bounded: volatile parts warn the player before critical failure, and the heart cannot be destroyed permanently.

### 5.4 Field adaptation

At safe pads, the player can enter a limited field-workshop view to:

- Detach and reattach accessible components.
- Reroute power priorities.
- Use carried repair material.
- Replace a destroyed connector with an emergency brace.
- Secure cargo or jettison dead weight.

The player cannot fabricate new major components in the field. Work consumes repair material and advances regional threat, preventing unlimited recovery.

### 5.5 Threats

The launch bestiary includes approximately 12 standard threat archetypes and five guardians:

- Feral maintenance machines defending obsolete routines.
- Automated security platforms with readable patrol and targeting logic.
- Piloted scavenger rigs that value survival and may retreat or bargain.
- Environmental organisms attracted to heat, vibration, or electricity.
- Region-specific industrial hazards that behave like enemies without intent.

Human or humanoid pilots visibly eject from destroyed rigs. The game does not reward attacking surrendered crews.

---

## 6. Salvage, Inventory, and Economy

### 6.1 Salvage

Salvage appears as intact components, damaged components, repair material, fabrication scrap, data plates, and settlement cargo. Large items must be physically carried on the Saint or towed. Small materials occupy abstract bins with visible capacity.

Scanning identifies a component's model and obvious damage. Full condition becomes known at the Reliquary or through an installed diagnostic tool.

### 6.2 Inventory

The Reliquary stores a bounded number of full components and a generous amount of basic scrap. Excess components must be installed, donated, recycled, or left behind. Storage upgrades are milestone rewards, not an endlessly purchasable sink.

The inventory supports filters by family, mass, condition, connector, and function. Saved build templates list missing substitutions instead of refusing to load.

### 6.3 Fabrication

The Reliquary can always fabricate emergency structure, connectors, one basic mobility set, and a low-output generator. Data plates unlock additional reliable patterns. Rare and region-defining components can only be salvaged, repaired, or received from settlements.

Fabrication consumes generic scrap and time between expeditions. It cannot duplicate unique guardian parts.

### 6.4 Settlement exchange

Settlements request components or materials for specific visible needs. Fulfilling a request changes local infrastructure and grants route intelligence, recovery support, repairs, fabrication patterns, or story consequences. The game shows both what the Saint would gain by keeping a part and what the settlement can accomplish with it.

There is no universal shop currency. Exchange is based on scrap, requested equipment, services, and relationships.

---

## 7. Regions and Story

### 7.1 Ash Basin

**Landscape:** Open scrapyards, collapsed rail lines, ash dunes, and crane forests.
**Mechanical lesson:** Assembly, extraction, basic power, and physical damage.
**Settlement:** Latch, a cooperative built inside a walking excavator.
**Guardian:** The Tallyman, an inventory machine that dismantles anything it cannot catalog.
**Vertical-slice scope:** Two routes, 35 component definitions, six standard threats, one settlement request, and the full guardian encounter.

### 7.2 Salt Relay

**Landscape:** Reflective flats crossed by transmission towers and electrical storms.
**Mechanical lesson:** Conductivity, grounding, power buffering, and route timing.
**Settlement:** Choir Nine, whose signal keepers coordinate safe storm windows.
**Guardian:** The Bell Array, a mobile resonator that weaponizes stored charge.

### 7.3 Verdant Works

**Landscape:** An overgrown chemical works where aggressive plant life consumes industrial heat.
**Mechanical lesson:** Corrosion, heat signatures, biological hazards, and nonviolent traversal.
**Settlement:** Mossmarket, a community cultivating machines and plants together.
**Guardian:** The Orchard Engine, which attacks heat sources while protecting its ecosystem.

### 7.4 Glass Furnace

**Landscape:** Ceramic foundries, lava channels, mirrored slag, and abandoned fabrication lines.
**Mechanical lesson:** Extreme heat, armor tradeoffs, coolant routing, and replacement labor.
**Settlement:** Kilnhome, divided between restoring mass production and dismantling it for housing.
**Guardian:** The White Crucible, a fabrication complex that builds disposable bodies around a central core.

### 7.5 Crown Engine

**Landscape:** A vertical industrial pilgrimage road leading into the atmospheric machine.
**Mechanical lesson:** Synthesis of power, heat, balance, cargo, and settlement support.
**Settlement:** A temporary gathering of characters and machines affected by prior decisions.
**Guardian:** The Crown Custodian, which tests whether the Saint is an authorized tool, a threat, or a successor.

### 7.6 Ending

At the Crown Engine, the player decides how the heart and accumulated machinery will be used. Available endings depend on settlement infrastructure, recovered knowledge, the condition of the Reliquary, and how often the player prioritized the Saint over communities.

Possible outcomes include restoring centralized atmospheric control, distributing the Saint's heart-pattern across regional machines, converting the Crown into a shared repair network, or abandoning restoration in favor of local adaptation. No outcome is identified as a universal perfect ending.

---

## 8. Progression and Replayability

### 8.1 Keeper knowledge

The player unlocks diagnostic capabilities, assembly overlays, fabrication patterns, and field techniques. Progression expands understanding and flexibility rather than directly increasing damage.

### 8.2 Reliquary upgrades

Milestone upgrades improve storage, repair efficiency, route scanning, recovery radius, fabrication, and workshop visualization. A campaign cannot maximize every branch, encouraging different logistical strategies.

### 8.3 Guardian relics

Each guardian yields one unique component and one data plate. The component may be installed, donated, or used in a regional project. Guardian components are transformative but impose meaningful mass, heat, shape, or ethical tradeoffs.

### 8.4 New pilgrimage mode

After the campaign, New Pilgrimage creates a remixed five-region journey using alternate route graphs, hazard combinations, settlement requests, component availability, and stronger guardian behaviors. It retains cosmetic workshop unlocks and discovered component documentation but not stored parts or power upgrades.

A stored seed allows players to replay or share a pilgrimage. Runtime dialogue remains authored; procedural generation selects compatible events and participants.

---

## 9. User Experience and Accessibility

### 9.1 Workshop interface

The workshop presents the Saint on a neutral isometric platform. The part library occupies a collapsible left panel; build analysis occupies the right. Players drag parts, rotate in fixed increments, and snap to highlighted attachment faces.

Overlays show structure, power, heat, mass and balance, weapon arcs, armor coverage, and cargo. Invalid connections are identified by location and reason. A deployment checklist distinguishes hard blockers from predicted risks.

Undo and redo cover the full workshop session. Named build snapshots save topology and preferred substitutions. Removing a supporting component previews every dependent part before confirmation.

### 9.2 Expedition interface

The normal HUD shows heart integrity, movement state, heat, power margin, weapon groups, repair material, cargo mass, and extraction direction. Individual component details remain hidden until inspected or damaged, keeping the driving view readable.

Damage alerts identify both the failed component and the consequence: “left coolant pump disabled; rear radiator isolated.” Selecting the alert enters Focus Mode and highlights the affected branch.

### 9.3 Controls

- Keyboard movement relative to camera, with optional point-to-move.
- Mouse aim, target selection, and interaction.
- Three configurable weapon-group inputs.
- Space for Focus Mode.
- Trackpad-friendly pan and zoom with edge scrolling disabled by default.
- Full key remapping and toggle alternatives for held inputs.

### 9.4 Accessibility

Version 1.0 includes scalable text and HUD, high-contrast overlays, color-independent network patterns, reduced motion, screen-shake controls, aim assistance, target lock, expanded Focus Mode, adjustable enemy damage and aggression, adjustable salvage recovery, subtitle controls, separate audio channels, and written equivalents for audio warnings.

Difficulty assists never disable story progress. Challenge records disclose active assists without judging them.

---

## 10. Visual and Audio Direction

### 10.1 Visual language

The world uses stylized low-poly 3D with strong silhouettes, worn enamel colors, ritual markings, and restrained texture resolution. Components must remain recognizable by shape at normal isometric zoom. Rust and damage support readability rather than covering every surface with noise.

Each region has a dominant material and color rhythm: charcoal steel in Ash Basin, white salt and electric blue in Salt Relay, saturated growth against oxidized industry in Verdant Works, ceramic white and furnace orange in Glass Furnace, and black brass with high-altitude sky colors at the Crown Engine.

The Saint is the primary visual character. Installed parts retain their original regional identity, so the final machine becomes a record of the route. Damage replaces or removes geometry in authored states rather than relying on uncontrolled mesh destruction.

### 10.2 Camera and effects

The camera keeps a fixed compass orientation to preserve navigation and asset readability. It supports bounded zoom, subtle look-ahead, and optional impact movement. Large structures may fade or cut away when they obscure the Saint.

Effects communicate systems: power pulses along active connectors, heat colors exposed metal and distorts air, coolant leaks leave a visible trail, unstable parts spark at an identifiable cadence, and balance warnings appear at the support polygon. Effects have reduced-motion and reduced-flash variants.

### 10.3 Audio

Every installed component contributes to the Saint's sound. Locomotion, generators, loose structure, cooling, weapons, and damaged parts form a dynamic mechanical mix. The player should hear a failing bearing or isolated radiator before opening the diagnostic view.

Music combines processed industrial rhythm, bowed metal, wind, and sparse melodic instruments associated with settlements. Combat adds layers based on threat and machine strain rather than switching to a disconnected track. The launch target is seven adaptive music suites, five regional ambience sets, and modular audio profiles for every component family.

---

## 11. Technical Architecture

### 11.1 Runtime targets

- Godot 4.x stable with statically typed GDScript.
- Native arm64 macOS export, signed and notarized for public distribution.
- 60 frames per second on an Apple Silicon MacBook at 1440×900 logical resolution.
- Retina scaling and common 16:10 and 16:9 aspect ratios.
- A fixed logical simulation step independent of rendering frame rate.
- A supported maximum of 150 installed component nodes and 24 active threats.
- Offline operation with no account, telemetry requirement, or model API.

### 11.2 System boundaries

| Component | Responsibility | Depends on |
|---|---|---|
| Assembly Model | Component graph, attachment topology, build serialization | Part catalog |
| Build Validator | Structural, collision, mobility, startup, and required-part checks | Assembly model |
| Network Solver | Power flow, priority shedding, heat transfer, connectivity | Assembly model, part definitions |
| Saint Runtime | Movement, commands, instantiated parts, runtime state | Validated assembly, input service |
| Damage Resolver | Hit routing, armor, integrity, detachment, cascade limits | Saint runtime, part definitions |
| Combat Director | Threat activation, pacing, retreat, guardian phases | Expedition state |
| Expedition Assembler | Reachable route graph, authored chunks, encounters, extraction | Region data, deterministic RNG |
| Salvage Service | Drops, cargo, extraction, condition, recovery | Expedition and campaign state |
| Campaign State | Regions, settlements, upgrades, blueprints, ending flags | Save service |
| Save Service | Versioned serialization, migration, autosave, recovery | Durable-state interfaces |
| Presentation Layer | Models, animation, effects, audio, HUD, workshop UI | Read-only views and typed commands |

The logical Assembly Model is independent of Godot scene nodes. The workshop edits a pure data graph; deployment validates and instantiates that graph into presentation and physics nodes. Runtime damage updates a run-state copy. Extraction converts surviving runtime state back into durable inventory records.

### 11.3 Content resources

Content is stored in typed Godot Resources with stable string identifiers:

- PartDefinition
- AttachmentDefinition
- MobilityProfile
- WeaponProfile
- ThreatDefinition
- GuardianDefinition
- RegionDefinition
- RouteChunkDefinition
- EncounterDefinition
- SettlementDefinition
- RequestDefinition
- BlueprintDefinition
- ReliquaryUpgrade
- StoryEventDefinition

Definitions contain design data and presentation references but no campaign-specific mutable state. An editor validation tool checks identifiers, references, attachment geometry metadata, resource bounds, fallback text, and model availability.

### 11.4 Assembly data flow

1. The workshop loads inventory records and a saved AssemblyGraph.
2. A player command adds, removes, rotates, or moves one component node.
3. Local attachment and collision checks run immediately.
4. The Network Solver recalculates affected structural, power, and heat branches.
5. The Build Validator publishes blockers, warnings, and derived performance ranges.
6. Deployment freezes a versioned graph snapshot and consumes the selected inventory records.
7. The Saint Runtime instantiates components from the snapshot.
8. Extraction returns surviving component states and cargo to campaign inventory.

Undo and redo store reversible graph commands rather than full scene snapshots. Expensive analysis is limited to the affected network branch where possible.

### 11.5 Expedition generation

Each expedition derives a seed from campaign seed, region identifier, route choice, and visit count. Generation selects compatible authored chunks and connects marked entrances. A reachability pass verifies that the start, required objective, and extraction can be traversed by the deployed locomotion profile.

Optional paths may require a tool or mobility capability if their requirement is signaled on the route map. The required path may be difficult for a build but never geometrically impossible after deployment validation.

Procedural generation controls layout, compatible encounters, salvage locations, weather timing, and event participants. It does not synthesize runtime dialogue, meshes, or component rules.

### 11.6 Determinism

Route construction, encounter selection, salvage identity, settlement events, and recovery results are deterministic for a stored seed. Combat physics is not required to reproduce at the individual rigid-body level across hardware. Saved games store resolved durable damage and inventory rather than attempting to replay physical combat.

Random streams are named by purpose so cosmetic variation cannot alter route or loot results.

### 11.7 Save system

Save data contains:

- Schema version and build identifier.
- Campaign seed, current region, route state, and story flags.
- Reliquary upgrades, blueprints, repair material, and generic scrap.
- Inventory records with part identifier, condition, and unique story flags.
- Saved assembly graphs and preferred substitutions.
- Settlement relationships and completed requests.
- Guardian outcomes and ending prerequisites.
- Settings references, checksum, and successful-save timestamp.

The game provides manual slots and three rotating autosaves. Autosaves occur before deployment, after extraction or recovery, after settlement decisions, and after guardian outcomes. Writes use a temporary file followed by atomic replacement.

### 11.8 Error handling and recovery

- A missing optional model or sound uses an obvious development fallback and a safe release fallback.
- Invalid content resources are logged and excluded before a campaign starts.
- A missing PartDefinition in a migrated save becomes inert scrap with preserved salvage value; the original identifier remains in diagnostic data.
- An invalid saved build opens in recovery mode, highlights disconnected nodes, and returns unresolvable components to inventory.
- Generation failure retries with bounded alternate chunk choices, then loads a small authored emergency route.
- A threat stuck outside navigation bounds is safely despawned without blocking objectives.
- Save checksum failure offers the newest valid rotating autosave while preserving the damaged file.
- Diagnostic export includes logs, build information, seed, and anonymized content identifiers without personal data.

---

## 12. Testing and Quality Strategy

### 12.1 Automated tests

**Assembly unit tests** cover attachment compatibility, graph connectivity, overlap, center of mass, support polygons, startup power, priority shedding, heat transfer, weapon arcs, and serialization.

**Property tests** generate bounded random legal graphs and verify that adding or removing components cannot create impossible references, negative mass, duplicated inventory ownership, or unbounded solver loops.

**Damage tests** cover armor interception, penetration, branch isolation, detachment, volatile warnings, heart protection, and salvage conversion.

**Expedition tests** generate every route seed fixture, verify required reachability, place extraction, validate encounter budgets, and confirm that mandatory objectives do not require unannounced equipment.

**Save tests** serialize and restore workshop, deployed, extracted, defeated, guardian, and ending states across supported schema versions.

**Smoke tests** deploy representative legged, tracked, hybrid, overheated, asymmetric, cargo-heavy, and emergency builds in every region, then extract or trigger recovery.

### 12.2 Performance tests

The stress fixture contains a 150-component Saint, 24 active threats, regional weather, maximum supported salvage objects, active damage effects, full audio mixing, and the standard HUD. It must sustain 60 FPS on the target MacBook profile at normal time and remain input-responsive during Focus Mode transitions.

Workshop analysis of a 150-component legal build must settle within 100 milliseconds after a local edit. Full validation may continue across frames but cannot block dragging or undo.

### 12.3 Playtest questions

Playtests evaluate:

- Whether players can predict why a build is legal or dangerous.
- Whether damage is understandable from silhouette, effects, and alerts.
- Whether ordinary components remain meaningful after rare salvage appears.
- Whether combat rewards preparation without eliminating improvisation.
- Whether defeat encourages a new build rather than abandonment.
- Whether settlement requests feel mechanically costly and emotionally grounded.
- Whether route information supports decisions without revealing the whole expedition.
- Whether the vertical slice produces at least two substantially different viable Saints.

### 12.4 Definition of done

A feature is complete when its rules are documented, assembly and save behavior are tested, failure states recover safely, accessibility variants exist, content passes validation, and performance meets the target MacBook profile.

---

## 13. Production Plan

### 13.1 Milestone zero: Mechanical foundation

Deliver the pure Assembly Model, component resources, attachment and collision validation, power solver, heat solver, build serialization, low-poly prototype parts, fixed isometric camera, and one greybox movement arena.

### 13.2 Milestone one: Vertical slice

Deliver the Ash Basin opening:

- The Reliquary workshop and route map.
- 35 production-quality component definitions.
- Legged and tracked locomotion.
- Power, heat, mass, balance, armor, weapons, tools, cargo, and field repair.
- Two expedition routes assembled from authored chunks.
- Six standard threat archetypes and the Tallyman guardian.
- Latch settlement and one consequential component request.
- Defeat recovery, manual save, rotating autosave, and accessibility basics.
- 60–90 minutes of polished play at target performance.

The vertical slice is the production gate. Full campaign work begins only if external players can build without developer help, understand a major failure, recover from defeat, and create multiple viable machine shapes.

### 13.3 Milestone two: Production systems

Complete all component families, inventory, fabrication, settlement exchange, Reliquary progression, expedition tools, full recovery rules, content validation, final save schema, and production asset pipeline.

### 13.4 Milestone three: Campaign content

Build Salt Relay, Verdant Works, Glass Furnace, and Crown Engine in order. Each region receives generation validation, performance profiling, guardian testing, and external playtesting before the next region begins.

### 13.5 Milestone four: Replayability and release

Add New Pilgrimage mode, final accessibility work, balance passes, performance optimization, localization preparation, signing, notarization, and release packaging.

---

## 14. AI-Assisted Development Workflow

GPT-5.6 Sol acts as lead architect and integrator. Its responsibilities include assembly and solver boundaries, cross-system changes, difficult debugging, performance optimization, save compatibility, and release acceptance.

OX Alpha acts as independent prototyper and challenger. Its responsibilities include isolated movement or weapon prototypes, alternate solver approaches, procedural-generation fixtures, test generation, balance critique, and adversarial review.

The models do not edit the same feature concurrently. Every task begins with a written contract defining owned files, public interfaces, invariants, fixtures, performance budgets, acceptance tests, and exclusions. Prototype code is not production code until the integrator validates it against the GDD and automated suite.

Generated component descriptions, events, or story material remain drafts until reviewed for tone, duplication, mechanical consistency, and real-world claims. No model service is called by the shipped game.

---

## 15. Commercial and Release Scope

### 15.1 Included in version 1.0

- Native macOS single-player campaign.
- Five regions, five guardians, and 12–15 standard expeditions.
- Approximately 80 component definitions and 12 standard threat archetypes.
- New Pilgrimage replay mode.
- Manual saves and rotating autosaves.
- English interface and dialogue with localization-ready data.
- Accessibility options defined in this document.
- Offline play with no account requirement.

### 15.2 Explicitly out of scope

- Multiplayer or cooperative play.
- Open-world seamless streaming.
- Mobile or touch-first controls.
- Flight, hovering, or fully aquatic locomotion.
- Real-time freeform welding or soft-body destruction.
- User-generated component geometry or public mod tools.
- Full voice acting.
- Runtime generative dialogue or content.
- Microtransactions, advertisements, paid currency, or required telemetry.

### 15.3 Future-compatible but uncommitted

The structure should not prevent Windows and Linux exports, additional regions, curated component packs, localization, controller support, or documented mod hooks. None is a version 1.0 commitment.

---

## 16. Risk Register

| Risk | Consequence | Mitigation |
|---|---|---|
| Assembly freedom creates unusable builds | Players feel punished after deployment | Clear legality checks, risk forecasts, emergency chassis, early playtests |
| One optimal build dominates | Salvage and improvisation collapse | Regional hazards, geometry tradeoffs, no item score, telemetry-free test matrices |
| Solver complexity hurts performance | Workshop and combat stutter | Pure bounded graphs, incremental updates, 150-part cap, early profiling |
| Damage cascades feel arbitrary | Players cannot learn from defeat | Visible connectors, warnings, Focus Mode, post-expedition failure report |
| Procedural routes become repetitive | Campaign loses wonder | Authored chunks, region-specific interactions, bounded 12–15 expedition scope |
| Part art workload grows | Production misses scope | 80-definition budget, shared materials, modular damage states, silhouette-first review |
| Physics breaks determinism | Saves or tests become unreliable | Deterministic generation, durable resolved state, no combat replay requirement |
| Ethical choices feel cosmetic | Story premise loses weight | Requests alter services, routes, recovery, guardians, and ending availability |
| MacBook performance degrades | Primary platform is missed | Fixed camera, low-poly assets, strict node budgets, target-hardware stress fixture |
| Model outputs diverge | Architecture fragments | Single integrator, written task contracts, test gates, reviewed content |

---

## 17. Acceptance Criteria for the Game

The version 1.0 design is fulfilled when:

1. A new player can complete the five-region campaign on a supported Apple Silicon Mac without an online account or model API.
2. The median first campaign lasts between seven and nine hours in external testing.
3. Every deployed build passes documented structural, collision, mobility, startup-power, and required-part validation.
4. Players can trace power loss, overheating, immobilization, and weapon failure to visible component topology.
5. Saving and loading preserves inventory ownership, build graphs, campaign consequences, and recovery state without duplicating or losing parts.
6. Required expedition paths are reachable by the validated deployed mobility profile.
7. The densest supported expedition and largest supported build meet the stated performance target.
8. External players can recover from defeat and produce a different viable build without developer intervention.
9. Every required audio warning has a visual or written equivalent, and difficulty assists preserve campaign access.
10. All shipped resources pass validation and the release contains none of the explicitly excluded version 1.0 features.

---

## 18. Design Summary

*Scrap Saint* succeeds if the player's machine feels authored by circumstance. Geometry creates capability, damage creates history, salvage creates temptation, and settlement needs create meaning beyond combat power. The pilgrimage campaign supplies a finishable premium structure; procedural routes and assembly combinations supply replayability without demanding an open world.

Every feature should strengthen physical machine identity, understandable engineering tradeoffs, adaptive survival, or the relationship between technology and community. Features that do not serve those purposes remain outside version 1.0.
