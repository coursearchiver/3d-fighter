extends SceneTree
## Run with Godot --headless --script res://tests/impact_test.gd.

class Controls extends FighterController:
	var direction := InputBuffer.NEUTRAL
	var buttons := 0

	func read(_fighter: Fighter) -> int:
		return InputBuffer.pack(direction, buttons)


var fight: Node
var p1: Fighter
var p2: Fighter
var player := Controls.new()
var defender := Controls.new()
var failures := 0


func _initialize() -> void:
	await process_frame
	var game := root.get_node("GameState")
	game.mode = game.Mode.VERSUS
	game.impact_rules = true
	game.player_character = load("res://data/characters/godette.tres")
	game.p2_character = load("res://data/characters/kenji.tres")
	change_scene_to_file("res://scenes/fight.tscn")
	await process_frame
	await process_frame
	fight = current_scene
	fight.set_physics_process(false)
	p1 = fight.fighters[0]
	p2 = fight.fighters[1]
	p1.controller = player
	p2.controller = defender
	_reset()
	_check_locomotion()

	_reset()
	_press(player, InputBuffer.LP)
	_step(18)
	_check("Light deals damage and builds stun on the defender", p2.health < p2.data.max_health and p2.meter > 0 and p1.meter == 0)

	_reset()
	_press(player, InputBuffer.HK)
	_step(36)
	_check("Crush below threshold deals damage without a choice window",
		p2.health < p2.data.max_health and not fight._finisher_lead and p2.meter == 0)

	_reset()
	p2.add_meter(650)
	defender.direction = 4
	_press(player, InputBuffer.HK)
	_step(32)
	_check("Holding back blocks Crush and denies the finisher", p2.health == p2.data.max_health and not fight._finisher_lead)

	_reset()
	p2.add_meter(650)
	player.buttons = InputBuffer.HK
	_wait_for_crush()
	_check("Circle opens the window at sufficient stun", fight._finisher_lead == p1 and p2.frozen)
	var clock: int = fight.timer_ticks
	_step(4)
	_check("Holding Circle cannot select a finisher", fight._finisher_choice == -1 and fight.timer_ticks == clock)
	player.buttons = 0
	_step()
	_press(player, InputBuffer.HK)
	_check("Max finisher stays locked below its threshold", fight._finisher_choice == -1)
	_step()
	var before := p2.health
	player.buttons = InputBuffer.HP
	defender.buttons = InputBuffer.HP
	_step()
	player.buttons = 0
	defender.buttons = 0
	_step(fight.FINISHER_WINDUP)
	_check("A matching defense reduces the Power finisher and clears stun",
		before - p2.health == 75 and p2.meter == 0 and not p1.frozen and not p2.frozen)

	_reset()
	p2.add_meter(950)
	_press(player, InputBuffer.HK)
	_wait_for_crush()
	before = p2.health
	_press(defender, InputBuffer.LP)
	_press(player, InputBuffer.HK)
	_step(fight.FINISHER_WINDUP)
	_check("An unmatched Max finisher deals full damage", before - p2.health == 380 and not fight._finisher_lead)

	_reset()
	p2.add_meter(950)
	_press(player, InputBuffer.HK)
	_wait_for_crush()
	before = p2.health
	_step(180)
	_check("The window expires if the attacker makes no choice", p2.health == before and not fight._finisher_lead and not p2.frozen)

	_reset()
	p2.health = 300
	p2.add_meter(950)
	_press(player, InputBuffer.HK)
	_wait_for_crush()
	_press(defender, InputBuffer.LP)
	_press(player, InputBuffer.HK)
	_step(fight.FINISHER_WINDUP)
	_check("A lethal finisher awards the round", p2.health == 0 and fight.round_winner == p1)

	_reset()
	_press(player, InputBuffer.LK)
	_step(15)
	_check("Cross grabs on its own", p2.state == Fighter.State.THROWN)
	print("%d Impact failure(s)" % failures)
	quit(int(failures > 0))


func _check_locomotion() -> void:
	_step(Fighter.DOUBLE_TAP_WINDOW + 1)
	player.direction = 6
	_step()
	var advance: Array = p1._animation_request(true)
	player.direction = 4
	_step()
	var retreat: Array = p1._animation_request(true)
	_check("Advance and retreat use separate FS4 strides",
		advance[0] == &"frank/walk_guard" and retreat[0] == &"frank/walk_back")
	_check("Advance and retreat have authored stride speeds",
		p1.data.frank_animations.get_animation(&"walk_guard").has_meta(&"stride_speed")
		and p1.data.frank_animations.get_animation(&"walk_back").has_meta(&"stride_speed"))

	_reset()
	player.direction = 2
	_press(player, InputBuffer.SIDESTEP)
	var toward: StringName = p1._animation_request(true)[0]
	_reset()
	_press(player, InputBuffer.SIDESTEP)
	var away: StringName = p1._animation_request(true)[0]
	_check("Inward and outward sidesteps use opposite step clips",
		[toward, away].has(&"frank/sidestep_left") and [toward, away].has(&"frank/sidestep_right"))


func _reset() -> void:
	player.direction = 5
	player.buttons = 0
	defender.direction = 5
	defender.buttons = 0
	fight.start_match()
	fight.start_fight_immediately()
	player.direction = 6
	for frame in 120:
		if p1.position.distance_to(p2.position) <= 0.84:
			break
		_step()
	player.direction = 5
	_step()


func _check(label: String, condition: bool) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1


func _press(controller: Controls, button: int) -> void:
	controller.buttons = button
	_step()
	controller.buttons = 0


func _step(frames := 1) -> void:
	for i in frames:
		fight.step()


func _wait_for_crush() -> void:
	for i in 45:
		if fight._finisher_lead:
			return
		_step()
