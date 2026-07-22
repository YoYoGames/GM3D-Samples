// Toggle physics debug draw for collider and suspension inspection.
if (keyboard_check_pressed(ord("P")))
{
	physicsDebugDraw = !physicsDebugDraw;
	physicsWorld.setDebugDrawEnabled(physicsDebugDraw);
	audio_play_sound(sndClick, 0, false);
}

// Hold RMB for manual camera mouselook. Otherwise auto-follow vehicle heading.
var _rmbHeld = mouse_check_button(mb_right);
if (_rmbHeld)
{
	var _yawDelta = window_mouse_get_delta_x() * camLookSense;
	var _pitchDelta = window_mouse_get_delta_y() * camLookSense;
	camComponent.updateMouselook(_yawDelta, _pitchDelta, -35.0, 70.0);
}
else
{
	var _carForward = carNode.getWorldForward();
	var _planarLenSq = _carForward.x * _carForward.x + _carForward.z * _carForward.z;
	if (_planarLenSq > 0.0001)
	{
		var _carPlanarForward = new GM3D_Vec3(_carForward.x, 0.0, _carForward.z);
		_carPlanarForward.normalize();
		var _followPitchRadians = degtorad(camPitchFollow);
		var _targetForward = new GM3D_Vec3(
			-_carPlanarForward.x * cos(_followPitchRadians),
			sin(_followPitchRadians),
			-_carPlanarForward.z * cos(_followPitchRadians)
		);
		var _targetRotation = GM3D_Quaternion.fromLookRotation(_targetForward);
		var _currentRotation = camNode.getLocalRotation();
		_currentRotation.slerp(_targetRotation, clamp(DELTA_SECONDS * camFollowTurnSpeed, 0.0, 1.0));
		camNode.setLocalRotation(_currentRotation);
	}
}

// Mouse wheel controls camera follow distance.
if (mouse_wheel_up())
{
	camDistanceTarget = max(camDistanceMin, camDistanceTarget - camZoomStep);
}
if (mouse_wheel_down())
{
	camDistanceTarget = min(camDistanceMax, camDistanceTarget + camZoomStep);
}

var _zoomBlend = clamp(DELTA_SECONDS * camZoomSmooth, 0.0, 1.0);
camDistance = camDistance + (camDistanceTarget - camDistance) * _zoomBlend;

// Read driving input and map it into throttle/brake logic.
var _forwardHeld = keyboard_check(ord("W")) || keyboard_check(vk_up);
var _reverseHeld = keyboard_check(ord("S")) || keyboard_check(vk_down);
var _leftHeld = keyboard_check(ord("A")) || keyboard_check(vk_left);
var _rightHeld = keyboard_check(ord("D")) || keyboard_check(vk_right);

var _speedMPS = physicsWorld.getVehicleSpeedMPS(carVehicle);
var _speedAbs = abs(_speedMPS);

carThrottle = 0.0;
carBrake = 0.0;

if (_forwardHeld && !_reverseHeld)
{
	if (_speedMPS < -0.75)
	{
		carBrake = 1.0;
	}
	else
	{
		carThrottle = 1.0;
	}
}
else if (_reverseHeld && !_forwardHeld)
{
	if (_speedMPS > 0.75)
	{
		carBrake = 1.0;
	}
	else
	{
		carThrottle = -1.0;
	}
}

// Speed-sensitive steering keeps handling stable at high velocity.
var _steerInputRaw = (_rightHeld ? 1.0 : 0.0) - (_leftHeld ? 1.0 : 0.0);
var _steerScale = clamp(1.0 - max(_speedAbs - 8.0, 0.0) / 15.0, 0.2, 1.0);
carSteering = _steerInputRaw * _steerScale;
carHandBrake = keyboard_check(vk_space) ? 1.0 : 0.0;

// Apply user input to the vehicle controller every frame.
physicsWorld.setVehicleInput(carVehicle, carThrottle, carSteering, carBrake, carHandBrake);

if (_speedAbs > 2.0)
{
	// Speed-based downforce for high-speed stability.
	var _downforce = _speedAbs * _speedAbs * 150.0;
	physicsWorld.addForce(carNode, new GM3D_Vec3(0.0, -_downforce, 0.0));
}

// Advance scene graph, step fixed physics, and publish interpolated transforms.
scene.update(DELTA_SECONDS);
physicsWorld.step(DELTA_SECONDS);
physicsWorld.interpolateForRender();

// Smooth follow camera behind the car.
var _carPos = carNode.getWorldPosition();
var _vel = physicsWorld.getLinearVelocity(carNode);
var _speed = sqrt(_vel.x * _vel.x + _vel.z * _vel.z);

var _target = new GM3D_Vec3(_carPos.x, _carPos.y + camHeight, _carPos.z);
var _camForward = camNode.getLocalForward();

var _camTarget = new GM3D_Vec3(
	_target.x + _camForward.x * camDistance,
	_target.y + _camForward.y * camDistance,
	_target.z + _camForward.z * camDistance
);

camPosition.lerp(_camTarget, clamp(DELTA_SECONDS * camSmooth, 0.0, 1.0));
camNode.setLocalPosition(camPosition);
