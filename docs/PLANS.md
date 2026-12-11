# Guardian Protocol — Upcoming Targets & Plans

**Hackathon:** Game for Good 2026 (CMRIT × Intel) — Track 2: AI Remake  
**Submission Deadline:** Dec 15, 2026 (12:00 PM IST)  
**Grand Finale:** Dec 17, 2026 @ Intel Office (Intel-powered Windows PC required)

---

## Completed Milestones
- [x] Offline Intel OpenVINO FastAPI + WebSocket server (`ws://127.0.0.1:8000/infer`)
- [x] Trained dual MLPs (`playstyle_model` + `squad_tactics_model`) on 4,000-sample dataset (`training_metrics.json`)
- [x] Sunlit natural 3D open-world (`CityBuilder.gd`) with `FastNoiseLite` PBR textures (`TextureUtils.gd`)
- [x] Normal rigged human character (`hero.glb` / `Xbot`) with `idle` / `walk` / `run` animations + `customize_appearance()` hook
- [x] Eco-Cruiser vehicle (`Vehicle.gd`), Solar Energy Rings (`EnergyRing.gd`), light frosted-glass HUD (`HUD.gd`)
- [x] Controls (`R` reset pos, `C` center camera, `F5` restart, `Esc`/`P` pause menu, `Tab` OpenVINO toggle)
- [x] Real 3D rigged FPS arms & hands (`fps_arms.glb` from `zees-games/zee-gs-weapons`)
- [x] Smooth non-boxy `CapsuleMesh` FPS arm/hand, removed left-hand phone, sculpted bevelled combat knife (`5`), and Right-Click Scope/ADS (`1` Rifle & `3` Sniper Railgun)
- [x] Removed floating gun bar; added 1st-person FPS right/left hands, left-hand tactical AI phone, and `5` Tactical Blade melee weapon
- [x] Upgraded to realistic FPS weapon models (`fps-asset-kit`: Assault Rifle, Pump Shotgun, Sniper Railgun, Heavy Launcher) + spinning brass/red shell casing ejection
- [x] 4-gun realistic arsenal (`1-4` / Mouse Wheel): Assault Rifle (`weapon_pulse.glb` brass tracers), Combat Shotgun (`blaster.glb` 7-pellet spread), Railgun (`weapon_railgun.glb`), Rocket Launcher (`weapon_rocket.glb` + `grenade.glb`) + ricochet impact sparks
- [x] Fixed `enemy_trooper.glb` forward facing + imported real 3D weapon & equipment `.glb` assets (`blaster.glb`, `grenade.glb`, `crate.glb`)
- [x] Textured, rigged 3D enemy trooper (`enemy_trooper.glb`) with skeletal `Idle`/`Walk`/`Run` animations and tactical role halo
- [x] Official `id-Software/DOOM` & `id-Software/Quake` reference repos cloned in `reference_sources/` (git-ignored) + Quake brick, Doom riveted steel, hazard stripe textures & Slipgate Archways
- [x] First-person Doom/Quake FPS mode (`F` toggle to 3rd-person) with weapon viewmodel, recoil, and procedural `SoundFX.gd` audio
- [x] Authentic Doom/Quake source-code mechanics: `PM_Accelerate` / `PM_AirAccelerate` bunny-hopping, view bobbing, 3-weapon arsenal (`1` Pulse, `2` Hitscan Railgun, `3` Splash Rocket + Rocket Jump), Armor, and red damage flash
- [x] Quake/Doom multi-level arena (`CityBuilder.gd` with ramps, bridges, cover pillars, Jump Pads), center crosshair (`HUD.gd`), blaster/muzzle flash (`Player.gd`), and armored mech `SquadUnit`s
- [x] EchoStrike 3D (*Doom × Quake* Track 2 remake): OpenVINO `SquadUnit`s with 3D role badges, wave progression, Game Over, and live AI Radar
- [x] Multi-character switching (`V` / Pause Menu): Sophia (`hero.glb`), Eve (`eve.glb` + Mixamo mocap), and Echo-Bot (`robot.glb`)
- [x] Git repository, documentation sync rules/skills, and Windows launch scripts

---

## Upcoming Targets & Roadmap

### Target 1 — In-Game Character Customization (Next)
- Add a **Customize Character** panel (accessible from Pause Menu or hotkey) allowing live color/outfit switching via `Player.customize_appearance(primary_col, joint_col)` and preset themes.
- Optionally add accessories/hats or swapable `.glb` character presets.

### Target 2 — AI-Powered NPCs & Living World (Planned)
- Re-introduce friendly/challenge NPCs driven directly by the trained `squad_tactics_model` outputs (`intercept`, `flank`, `ambush_beacon`, `swarm`, `hazard_intensity`) over the existing OpenVINO WebSocket.
- Add dynamic OpenVINO world events (wind gusts, energy surges, adaptive checkpoint challenges).

### Target 3 — Visual, Audio & Minimap Polish
- Add a top-down **Minimap / Radar** in `HUD.gd` showing Solar Rings and Eco-Cruiser location.
- Add synthesized Web/Godot sound effects (jump, ring chime, Eco-Cruiser boost, button clicks).
- Replace Eco-Cruiser procedural mesh with a sleek `.glb` vehicle model.

### Target 4 — Windows Intel PC Packaging & Final Demo Prep (Before Dec 15)
- Export `GuardianProtocol.exe` from Godot 4.3 on Windows.
- Test `setup_windows.bat` + `launch_windows.bat` end-to-end on an Intel-powered Windows PC.
- Prepare a 3-minute live demo script highlighting `Tab` toggle, 3 ms OpenVINO telemetry, and training metrics.
