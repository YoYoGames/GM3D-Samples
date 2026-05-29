// Apply mouse-look while the right mouse button is held
var _look = applyMouselook(camYaw, camPitch, sense);
camYaw = _look.yawDegrees;
camPitch = _look.pitchDegrees;

// Gather movement input in camera-local space
camPos = moveCam(
	camPos,
	camYaw,
	camPitch,
	camSpeed,
	fast
);

// Push the updated controller state into the scene camera node
setCamera(camNode, camPos, camYaw, camPitch);

// Flush inherited scene updates after camera transforms
event_inherited();
