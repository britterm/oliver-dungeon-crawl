extends RefCounted

const KEYS = {
	"west":[KEY_A,KEY_LEFT],"east":[KEY_D,KEY_RIGHT],"north":[KEY_W,KEY_UP],"south":[KEY_S,KEY_DOWN],
	"parry":[KEY_R],"sprint":[KEY_SHIFT],"dodge":[KEY_CTRL,KEY_SPACE],"second":[KEY_E],"charge":[KEY_Q],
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

static func read(aim:Vector2,ignore_click:bool) -> Dictionary:
	return {
		"move":Input.get_vector("west","east","north","south"),
		"aim":aim,"sprint":Input.is_action_pressed("sprint"),
		"parry":Input.is_action_just_pressed("parry"),
		"dodge":Input.is_action_just_pressed("dodge"),
		"alt":Input.is_action_pressed("second"),
		"attack":not ignore_click and (Input.is_action_pressed("fire") or Input.is_action_just_pressed("fire")),
		"charge":Input.is_action_pressed("charge"),
		"interact":Input.is_action_just_pressed("interact")
	}
