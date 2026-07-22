// Apply mouselook while the right mouse button is held.
if (mouse_check_button(mb_right))
{
	var _yawDelta = window_mouse_get_delta_x() * sense;
	camComponent.updateMouselook(_yawDelta, window_mouse_get_delta_y() * sense, -85.0, 85.0);
}

// Gather movement input in camera-local space
camPos = moveCam(
	camPos,
	camNode,
	camSpeed,
	fast
);

// Push the updated controller position into the scene camera node.
camNode.setLocalPosition(camPos);

// Flush inherited scene updates after camera transforms
event_inherited();
