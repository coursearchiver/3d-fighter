# UF0 combat

Select Godette in **Versus CPU**, **Local Versus**, or **Training**. The move list is available from the pause menu. The original roster continues to use its existing bindings.

| Action | PlayStation | Xbox | P1 keyboard |
| --- | --- | --- | --- |
| Move, jump, crouch | D-pad | D-pad | W A S D |
| Light | Square | X | U |
| Heavy | Triangle | Y | I |
| Grab or throw escape | Cross | A | J |
| Meter attack | Circle | B | K |
| Spirit | R1 | RB | L |

Hold away from the opponent to guard. Hold down-away to guard low. Double-tap toward or away to dash, or down to sidestep. Try forward or down with Light and Heavy for different attacks. Circle spends 20% for Power Strike. Forward + Circle spends 35% for Shoulder Rush, down + Circle spends 65% for Rising Kick, and back + Circle spends a full meter for Fury Strike. Spirit spends half a meter and boosts the next strike by 25%.

Godette uses 32 retargeted clips from the supplied Frank Fighting Set, including locomotion, attacks, throws, and reactions. Jab and Step-in Cross use slices from the FS4 Attack1 take. The standing and crouching guards, forward and backward QuickWalks, dashes, and left and right QuickSteps use the FS4 Basic and Locomotion takes. The bake tool reads the corresponding ranges from the recorded Unity metadata values and uses the authored walk travel to set playback speed in combat. To regenerate the animation library after importing the project, run `godot --headless --script res://tools/build_frank_vrm.gd`. Combat timing is defined in `data/moves/godette/` and runs through the existing fight scene.

The controls follow the face-button roles and special directions documented in the [FE0 controls guide](https://xn--1-td6bm19b.com/psp-fe0/kihon.html) and [system guide](https://xn--1-td6bm19b.com/psp-fe0/system.html). Godette uses the project's standard K.O. rules, with original timing, meter costs, and damage. [REA](https://github.com/morluto/rea) 5.0 reported both the CSO and the supplied ISO as unsupported. [PSPRecomp](https://github.com/sp00nznet/psprecomp) confirmed disc ID ULJS00069 and version 1.02 from the supplied ISO and from an ISO decoded temporarily from the CSO. The disc was used only for identification.

Low-Poly Godette is by SirRichard94, adapted to VRM by Lyuma under CC BY 3.0. See [Godetteâ€™s credits](../assets/characters/godette/LICENSE.md). Angelika is a local fighter with her own authored guard adjustment, animation library, and move tuning. Its VRM metadata prohibits redistribution and violent use. The branch ships Godette as the VRM fighter. Angelika’s roster and move files stay local.

## Unity controller reference

`DemoScene_Char1.controller` sequences authored walks, steps, a dodge, a turn, and a cinematic attack. `DemoScene_Char2.controller` plays the reaction demo. `DemoScene_ComboMan.controller` sequences combos, sprint, weaving, and turns. All three use exit-time transitions without input parameters. Godot uses the authored clips and keeps movement, facing, and hit timing under the fight simulation.
