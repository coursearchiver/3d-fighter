# Impact combat

Choose **Combat: Impact** on the main menu, then start **Vs CPU** or **Versus (2 Players)**. Select **Combat: Classic** to use the standard move lists and supers. Impact is the initial selection per session. Training, Arcade, online matches, and replay playback use Classic. Impact matches currently play without replay recording.

| Action | PlayStation | Xbox | P1 keyboard |
| --- | --- | --- | --- |
| Light | Square | X | U |
| Heavy | Triangle | Y | I |
| Grab or escape | Cross | A | J |
| Crush | Circle | B | K |
| Guard | Hold back | Hold back | Hold away from the opponent |

Clean hits and throws build stun on the opponent. Stun begins to decay after two seconds without a hit. Land Crush on an opponent with at least 30% stun to stop the clock and open a finisher choice. Square selects Quick at 30%, Triangle selects Power at 57.5%, and Circle selects Max at 85%. The defender can guess the same button to reduce damage. The attacker must release Circle before using it again to select Max. The round still uses the project's standard K.O. and timeout rules.

This ruleset takes its strike, grab, Crush, and finisher structure from the [FE3 controls reference](https://gamefaqs.gamespot.com/ps2/924398-ultraman-fighting-evolution-3/faqs/33932). Stun thresholds, timing, damage, and the roster's animations are authored for this Godot project.

WSL Ubuntu identified the ISO's `SLPS_254.41` as a 32-bit MIPS executable with R5900 flags. REA 5 rejected the executable architecture, so combat routines were not recovered from the binary. The [ufe3-recomp project](https://github.com/idiazraz/ufe3-recomp) documents incomplete 3D rendering. The disc executable was inspected outside the Godot workspace's game resources. No disc art, animation, audio, or code ships with Impact.
