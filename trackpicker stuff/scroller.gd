extends ScrollContainer


#change these if u want
var dragspeed: float = 1.0
var mindrag: float = 8.0
#dont change below


var helddown: bool = false
var dragging: bool = false

var startdrag: Vector2
var startscroll: float


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var mouse_pos := get_local_mouse_position()

				if Rect2(Vector2.ZERO, size).has_point(mouse_pos):
					helddown = true
					dragging = false

					startdrag = mouse_pos
					startscroll = scroll_horizontal

			else:
				helddown = false
				dragging = false

	if event is InputEventMouseMotion and helddown:
		var mouse_pos := get_local_mouse_position()
		var distance := mouse_pos.x - startdrag.x

		if absf(distance) >= mindrag:
			dragging = true

		if dragging:
			scroll_horizontal = roundi(
				startscroll - distance * dragspeed
			)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		helddown = false
		dragging = false
