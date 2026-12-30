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
var pending := 0.0
var direction := Vector2.ZERO

func reset():
	pending=0.0
	direction=Vector2.ZERO

func capture(e:InputEvent):
	if not e.is_pressed() or e.is_echo(): return
	if e.is_action_pressed("dodge") or (e is InputEventKey and e.physical_keycode in KEYS.dodge):
		pending=BUFFER
		direction=Input.get_vector("west","east","north","south")

func read(aim:Vector2,ignore_click:bool,dt:float,cooldown:float) -> Dictionary:
	var move:=Input.get_vector("west","east","north","south")
	var roll:=false
	if pending>0:
		if direction.is_zero_approx(): direction=move
		if cooldown<=dt and not direction.is_zero_approx():
			move=direction
			roll=true
			reset()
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
