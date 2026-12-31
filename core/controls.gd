extends RefCounted

const KEYS = {
	"west":[KEY_A,KEY_LEFT],"east":[KEY_D,KEY_RIGHT],"north":[KEY_W,KEY_UP],"south":[KEY_S,KEY_DOWN],
	"parry":[KEY_R],"sprint":[KEY_SHIFT],"dodge":[KEY_CTRL,KEY_SPACE,KEY_X],"second":[KEY_E],"charge":[KEY_Q],
	"interact":[KEY_F],"bag":[KEY_TAB],"pause":[KEY_ESCAPE,KEY_P],"map":[KEY_M],"drink":[KEY_H]
}

static func install():
	for action in KEYS:
		if InputMap.has_action(action): continue
		InputMap.add_action(action)
		for key in KEYS[action]:
			var e:=InputEventKey.new()
			e.keycode=key
			InputMap.action_add_event(action,e)
	if not InputMap.has_action("fire"):
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		InputMap.add_action("fire")
		InputMap.action_add_event("fire",click)
		var parry:=InputEventMouseButton.new()
		parry.button_index=MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("parry",parry)

		var wheel:=InputEventMouseButton.new()
		wheel.button_index=MOUSE_BUTTON_MIDDLE
		InputMap.action_add_event("dodge",wheel)

# Latch the press between physics ticks, including very short key taps.
# Modifier chords may arrive in either order. Pause and blur discard the queue.
const BUFFER = 0.16
const RETAP = 0.26
var pending := 0.0
var direction := Vector2.ZERO
var sprint_gap := 0.0
var recent_sprint := 0.0
var last_move := Vector2.ZERO
var ctrl_held := false

func reset():
	pending=0.0
	direction=Vector2.ZERO
	sprint_gap=0.0
	recent_sprint=0.0
	last_move=Vector2.ZERO
	ctrl_held=false

func capture(e:InputEvent):
	var move:=Input.get_vector("west","east","north","south")
	var trigger:=e.is_action_pressed("dodge")
	if e is InputEventKey:
		var code:Key=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
		# Some keyboards report a modifier change only on the repeating
		# direction event. Consume that edge once, never on every repeat.
		if code==KEY_CTRL:
			ctrl_held=e.pressed
		elif e.is_echo() and code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
			trigger=e.ctrl_pressed and not ctrl_held
			ctrl_held=e.ctrl_pressed
		if not e.pressed:
			if code==KEY_SHIFT:
				sprint_gap=RETAP if not move.is_zero_approx() else 0.0
			elif move.is_zero_approx(): sprint_gap=0.0
			return
		if not e.is_echo():
			if code==KEY_SHIFT:
				# Hold the direction and re-tap Shift to avoid a three-key chord.
				trigger=sprint_gap>0 and not move.is_zero_approx()
				sprint_gap=0
			elif code in KEYS.dodge: trigger=true
	if trigger:
		pending=BUFFER
		direction=last_move if move.is_zero_approx() and recent_sprint>0 else move

func read(aim:Vector2,ignore_click:bool,dt:float,cooldown:float) -> Dictionary:
	var move:=Input.get_vector("west","east","north","south")
	sprint_gap=maxf(0,sprint_gap-dt)
	recent_sprint=maxf(0,recent_sprint-dt)
	if Input.is_action_pressed("sprint") and not move.is_zero_approx():
		last_move=move
		recent_sprint=0.075
	var roll:=false
	if pending>0:
		if direction.is_zero_approx(): direction=move
		if cooldown<=dt and not direction.is_zero_approx():
			move=direction
			roll=true
			pending=0.0
			direction=Vector2.ZERO
			sprint_gap=0.0
		else: pending=maxf(0.0,pending-dt)
	return {
		"move":move,
		"aim":aim,"sprint":Input.is_action_pressed("sprint"),
		"parry":Input.is_action_just_pressed("parry"),
		"dodge":roll,
		"alt":Input.is_action_pressed("second"),
		"attack":not ignore_click and (Input.is_action_pressed("fire") or Input.is_action_just_pressed("fire")),
		"charge":Input.is_action_pressed("charge"),
		"interact":Input.is_action_just_pressed("interact")
	}
