extends SceneTree
const Controls = preload("res://core/controls.gd")
func _init():
	Controls.install()
	var buffer:=Controls.new()
	var key:=InputEventKey.new()
	key.keycode=KEY_SPACE
	key.pressed=true
	key.shift_pressed=true
	Input.action_press("sprint")
	Input.action_press("north")
	buffer.capture(key)
	# Movement can be released between the physical press and the simulation tick.
	Input.action_release("north")
	var cmd:=buffer.read(Vector2.RIGHT,false,0.016,0)
	assert(cmd.sprint and cmd.dodge and cmd.move==Vector2.UP)
	assert(not buffer.read(Vector2.RIGHT,false,0.016,0).dodge)
	# Quick chords and presses near the end of cooldown should fire exactly once.
	for code in [KEY_CTRL,KEY_SPACE,KEY_X]:
		key.keycode=code
		buffer.capture(key)
		assert(not buffer.read(Vector2.RIGHT,false,0.016,0.09).dodge)
		Input.action_press("north")
		assert(not buffer.read(Vector2.RIGHT,false,0.016,0.074).dodge)
		cmd=buffer.read(Vector2.RIGHT,false,0.016,0.01)
		assert(cmd.dodge and cmd.move==Vector2.UP)
		Input.action_release("north")
	buffer.capture(key)
	buffer.read(Vector2.ZERO,false,0.20,0.5)
	Input.action_press("north")
	assert(not buffer.read(Vector2.RIGHT,false,0.016,0).dodge)
	buffer.capture(key)
	buffer.reset()
	assert(not buffer.read(Vector2.RIGHT,false,0.016,0).dodge)
	# Chromebook route needs only two keys. W stays down throughout.
	key.keycode=KEY_SHIFT
	key.pressed=false
	buffer.capture(key)
	buffer.read(Vector2.RIGHT,false,0.08,0)
	key.pressed=true
	buffer.capture(key)
	cmd=buffer.read(Vector2.RIGHT,false,0.016,0)
	assert(cmd.move==Vector2.UP and cmd.dodge)
	key.pressed=false
	buffer.capture(key)
	buffer.read(Vector2.RIGHT,false,0.32,0)
	key.pressed=true
	buffer.capture(key)
	assert(not buffer.read(Vector2.RIGHT,false,0.016,0).dodge)
	# If a key matrix drops W just before Space, keep the sprint direction.
	Input.action_release("north")
	key.keycode=KEY_SPACE
	buffer.capture(key)
	cmd=buffer.read(Vector2.RIGHT,false,0.016,0)
	assert(cmd.move==Vector2.UP and cmd.dodge)
	# Ctrl can first appear as a modifier on a repeated W key.
	Input.action_press("north")
	key.keycode=KEY_W
	key.echo=true
	key.ctrl_pressed=true
	buffer.capture(key)
	assert(buffer.read(Vector2.RIGHT,false,0.016,0).dodge)
	buffer.capture(key)
	assert(not buffer.read(Vector2.RIGHT,false,0.016,0).dodge)
	Input.action_release("north")
	Input.action_release("sprint")
	print("PASS sprint dodge, two-key retap, direction loss, modifier repeat, cooldown and blur")
	quit()
