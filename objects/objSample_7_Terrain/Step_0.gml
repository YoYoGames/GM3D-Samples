// Toggle physics debug draw.
if (keyboard_check_pressed(ord("P")))
{
	physicsDebugDraw = !physicsDebugDraw;
	physicsWorld.setDebugDrawEnabled(physicsDebugDraw);
	audio_play_sound(sndClick, 0, false);
}

// Camera zoom with mouse wheel.
if (mouse_wheel_up())
{
	camDistanceTarget = max(camDistanceMin, camDistanceTarget - camZoomStep);
}
if (mouse_wheel_down())
{
	camDistanceTarget = min(camDistanceMax, camDistanceTarget + camZoomStep);
}

// Detect vehicle proximity for enter/exit prompt.
var _charPos = characterNode.getWorldPosition();
var _vehiclePos = vehicleNode.getWorldPosition();
var _distToVehicle = _charPos.distanceTo(_vehiclePos);
vehicleInRangeOfCharacter = (_distToVehicle <= vehicleInteractionDistance);

// Handle vehicle enter/exit with E key.
if (keyboard_check_pressed(ord("E")))
{
	if (!inVehicle && vehicleInRangeOfCharacter)
	{
		// Enter vehicle: remove character from physics, hide character model, switch to vehicle input.
		inVehicle = true;
		characterSavedPosition = characterNode.getWorldPosition();
		physicsWorld.removeCharacter(characterNode);
		if (characterVisualRoot != undefined)
		{
			sampleSetSubtreeMeshesEnabled(characterVisualRoot, false);
		}
		// Switch to vehicle camera zoom limits (wider view for driving)
		camDistanceMin = camDistanceMinVehicle;
		camDistanceMax = camDistanceMaxVehicle;
		audio_play_sound(sndClick, 0, false);
	}
	else if (inVehicle)
	{
		// Exit vehicle: reposition at vehicle, then restore character to physics, resume character movement.
		inVehicle = false;

		// Position character right next to the vehicle's CURRENT
		// position/orientation (not the character's stale pre-entry
		// position, since the vehicle has likely moved).
		var _vehicleWorldPos = vehicleNode.getWorldPosition();
		var _vehicleRight = vehicleNode.getWorldRight();

		// Position character 3 units to the side of the vehicle (offset from center)
		var _exitX = _vehicleWorldPos.x + _vehicleRight.x * 3.0;
		var _exitZ = _vehicleWorldPos.z + _vehicleRight.z * 3.0;
		var _exitPos = new GM3D_Vec3(
			_exitX,
			terrainComponent.getHeightAtWorld(_exitX, _exitZ) + 0.5,
			_exitZ
		);

		// Set position BEFORE adding character back to physics world
		characterNode.setLocalPosition(_exitPos);

		// Now add character back to physics world at the correct position
		physicsWorld.addCharacter(characterNode);
		physicsWorld.setCharacterVelocity(characterNode, new GM3D_Vec3());

		// Restore character camera zoom limits (narrower view for on-foot movement)
		camDistanceMin = camDistanceMinCharacter;
		camDistanceMax = camDistanceMaxCharacter;

		if (characterVisualRoot != undefined)
		{
			sampleSetSubtreeMeshesEnabled(characterVisualRoot, true);
		}

		audio_play_sound(sndClick, 0, false);
	}
}

// Reset an overturned vehicle in place: keep its current position and
// heading, but reset its orientation upright and clear all motion.
if (inVehicle && keyboard_check_pressed(ord("R")))
{
	var _vehicleWorldPos = vehicleNode.getWorldPosition();
	var _vehicleForward = vehicleNode.getWorldForward();
	var _vehicleForwardPlanar = new GM3D_Vec3(_vehicleForward.x, 0.0, _vehicleForward.z);
	if (_vehicleForwardPlanar.lengthSq() <= 0.000001)
	{
		_vehicleForwardPlanar.set(0.0, 0.0, 1.0);
	}
	else
	{
		_vehicleForwardPlanar.normalize();
	}

	var _resetYaw = radtodeg(arctan2(-_vehicleForwardPlanar.x, -_vehicleForwardPlanar.z)) + 180.0;
	var _resetRotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_resetYaw));

	physicsWorld.setBodyPositionRotation(
		vehicleNode, _vehicleWorldPos, _resetRotation.normalizeSafe(0.000001), true
	);
	physicsWorld.setLinearVelocity(vehicleNode, new GM3D_Vec3());
	physicsWorld.setAngularVelocity(vehicleNode, new GM3D_Vec3());

	audio_play_sound(sndClick, 0, false);
}

var _moveLenSq = 0.0;
var _moveDir = new GM3D_Vec3();
var _runHeld = false;

// Handle character movement (WASD, Space, Shift for walk) when not in vehicle.
if (!inVehicle)
{
	// Clear vehicle input while the character is on foot.
	carThrottle = 0.0;
	carSteering = 0.0;
	carBrake = 0.0;
	carHandBrake = 0.0;
	physicsWorld.setVehicleInput(carVehicle, 0.0, 0.0, 0.0, 0.0);

	var _prevGroundState = playerGroundState;
	var _isGrounded =
		(_prevGroundState == GM3D_ECharacterGroundState.OnGround)
		|| (_prevGroundState == GM3D_ECharacterGroundState.NotSupported);

	// Gather movement input relative to the camera's planar axes, so WASD
	// always moves relative to what the camera is showing rather than the
	// character's own (otherwise static) facing direction.
	var _forwardInput = keyboard_check(ord("W")) - keyboard_check(ord("S"));
	var _rightInput = keyboard_check(ord("D")) - keyboard_check(ord("A"));
	var _jumpPressed = keyboard_check_pressed(vk_space);
	_runHeld = !keyboard_check(vk_shift);

	var _cameraForward = camNode.getLocalForward();
	var _forwardPlanar = new GM3D_Vec3(_cameraForward.x, 0.0, _cameraForward.z);
	if (_forwardPlanar.lengthSq() <= 0.000001)
	{
		_forwardPlanar.set(0.0, 0.0, 1.0);
	}
	else
	{
		_forwardPlanar.normalize();
	}

	var _cameraRight = camNode.getLocalRight();
	var _rightPlanar = new GM3D_Vec3(_cameraRight.x, 0.0, _cameraRight.z);
	if (_rightPlanar.lengthSq() <= 0.000001)
	{
		_rightPlanar.set(1.0, 0.0, 0.0);
	}
	else
	{
		_rightPlanar.normalize();
	}

	_moveDir = new GM3D_Vec3(
		-_forwardPlanar.x * _forwardInput + _rightPlanar.x * _rightInput,
		0.0,
		-_forwardPlanar.z * _forwardInput + _rightPlanar.z * _rightInput
	);

	_moveLenSq = _moveDir.lengthSq();
	if (_moveLenSq > 0.000001)
	{
		_moveDir.normalize();
	}

	var _moveScale = _runHeld ? runSpeed : walkSpeed;

	// Jump input.
	if (_jumpPressed)
	{
		if (_isGrounded)
		{
			playerVerticalVel = jumpSpeed;
			jumpCount = 1;
		}
		else if (jumpCount < maxJumpCount)
		{
			playerVerticalVel = doubleJumpSpeed;
			jumpCount += 1;
		}
	}

	// Apply gravity and update vertical velocity.
	if (_isGrounded)
	{
		if (playerVerticalVel < 0.0)
		{
			playerVerticalVel = 0.0;
		}
	}
	else
	{
		playerVerticalVel -= 9.81 * DELTA_SECONDS;
	}

	playerVel.x = _moveDir.x * _moveScale;
	playerVel.y = playerVerticalVel;
	playerVel.z = _moveDir.z * _moveScale;
	physicsWorld.setCharacterVelocity(characterNode, playerVel);

	// Rotate the visible character model (not the physics/controller node)
	// to face the direction it's moving in, camera-relative.
	if (characterVisualRoot != undefined && _moveLenSq > 0.000001)
	{
		var _moveYaw = radtodeg(arctan2(-_moveDir.x, -_moveDir.z)) + 180.0;
		var _avatarRot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_moveYaw));
		characterVisualRoot.setLocalRotation(_avatarRot.normalizeSafe(0.000001));
	}
}
else
{
	// Vehicle input mode (WASD, Space for handbrake).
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

	// Apply vehicle input.
	physicsWorld.setVehicleInput(carVehicle, carThrottle, carSteering, carBrake, carHandBrake);

	if (_speedAbs > 2.0)
	{
		var _downforce = _speedAbs * _speedAbs * 150.0;
		physicsWorld.addForce(vehicleNode, new GM3D_Vec3(0.0, -_downforce, 0.0));
	}
}

// Hold RMB for manual camera mouselook. Otherwise auto-follow the vehicle's
// heading while driving, or the character's movement direction while moving
// on foot.
if (mouse_check_button(mb_right))
{
	var _yawDelta = window_mouse_get_delta_x() * lookSense;
	var _pitchDelta = window_mouse_get_delta_y() * lookSense;
	camComponent.updateMouselook(_yawDelta, _pitchDelta, -35.0, 70.0);
}
else
{
	var _followForward = undefined;
	if (inVehicle)
	{
		_followForward = vehicleNode.getWorldForward();
	}
	else if (_moveLenSq > 0.000001)
	{
		// Keep the camera behind forward movement, but do not turn it around
		// while the character is walking backwards toward the camera.
		var _cameraForwardForFollow = camNode.getLocalForward();
		var _cameraViewPlanar = new GM3D_Vec3(
			-_cameraForwardForFollow.x,
			0.0,
			-_cameraForwardForFollow.z
		);
		if (_cameraViewPlanar.lengthSq() > 0.000001)
		{
			_cameraViewPlanar.normalize();
			var _movementViewDot = _moveDir.dot(_cameraViewPlanar);
			if (_movementViewDot > 0.1)
			{
				_followForward = _moveDir;
			}
		}
	}

	if (_followForward != undefined)
	{
		var _followPlanarLenSq = _followForward.x * _followForward.x + _followForward.z * _followForward.z;
		if (_followPlanarLenSq > 0.0001)
		{
			var _followPlanarForward = new GM3D_Vec3(_followForward.x, 0.0, _followForward.z);
			_followPlanarForward.normalize();
			var _followPitchRadians = degtorad(camPitchFollow);
			var _targetForward = new GM3D_Vec3(
				-_followPlanarForward.x * cos(_followPitchRadians),
				sin(_followPitchRadians),
				-_followPlanarForward.z * cos(_followPitchRadians)
			);
			var _targetRotation = GM3D_Quaternion.fromLookRotation(_targetForward);
			var _currentRotation = camNode.getLocalRotation();
			_currentRotation.slerp(_targetRotation, clamp(DELTA_SECONDS * camFollowTurnSpeed, 0.0, 1.0));
			camNode.setLocalRotation(_currentRotation);
		}
	}
}

// Update scene graph and physics.
scene.update(DELTA_SECONDS);
physicsWorld.step(DELTA_SECONDS);
physicsWorld.interpolateForRender();

if (!inVehicle)
{
	playerGroundState = physicsWorld.getCharacterGroundState(characterNode);
	var _groundedNow =
		(playerGroundState == GM3D_ECharacterGroundState.OnGround)
		|| (playerGroundState == GM3D_ECharacterGroundState.NotSupported);

	if (_groundedNow)
	{
		if (!_isGrounded || playerVerticalVel <= 0.0)
		{
			jumpCount = 0;
		}

		if (playerVerticalVel < 0.0)
		{
			playerVerticalVel = 0.0;
		}
	}

	playerVel = physicsWorld.getCharacterVelocity(characterNode);

	// Switch between idle/walk/run/jump animation based on ground state and
	// planar movement speed.
	if (avatarAnimComp != undefined)
	{
		var _speedPlanar = sqrt(playerVel.x * playerVel.x + playerVel.z * playerVel.z);
		var _isMoving = _speedPlanar > 0.25;
		var _isRunning = _groundedNow && _isMoving && _runHeld;

		var _targetAnim = avatarIdleAnim;
		if (_groundedNow)
		{
			if (_isMoving)
			{
				_targetAnim = (_isRunning && avatarRunAnim >= 0) ? avatarRunAnim : avatarWalkAnim;
			}
		}
		else if (avatarJumpAnim >= 0)
		{
			_targetAnim = avatarJumpAnim;
		}

		if (_targetAnim != avatarAnimCurrent)
		{
			avatarAnimComp.setTime(0.0);
			avatarAnimComp.play(_targetAnim, _targetAnim != avatarJumpAnim);
			avatarAnimCurrent = _targetAnim;
		}

		if (_targetAnim == avatarJumpAnim)
		{
			avatarAnimComp.setSpeed(1.0);
		}
		else if (_targetAnim == avatarRunAnim)
		{
			avatarAnimComp.setSpeed(clamp(_speedPlanar / max(runSpeed, 0.001), 1.0, 2.2));
		}
		else
		{
			avatarAnimComp.setSpeed(clamp(_speedPlanar / max(walkSpeed, 0.001), 0.7, 1.6));
		}
	}
}

// Update third-person follow camera with simple occlusion handling. Follows
// the character, or the vehicle while driving.
var _focusNode = inVehicle ? vehicleNode : characterNode;
var _focusPos = _focusNode.getWorldPosition();
var _camForward = camNode.getLocalForward();

var _camPivot = new GM3D_Vec3(
	_focusPos.x,
	_focusPos.y + camHeight,
	_focusPos.z
);

var _desiredDistance = camDistanceTarget;
var _desiredOffset = new GM3D_Vec3(
	_camForward.x * camDistanceTarget,
	_camForward.y * camDistanceTarget,
	_camForward.z * camDistanceTarget
);

var _desiredOffsetLen = _desiredOffset.length();
if (_desiredOffsetLen > 0.000001)
{
	var _rayDir = _desiredOffset.clone();
	_rayDir.normalize();

	// Ignore the focus body's own colliders so the camera raycast can't
	// self-occlude against the vehicle or character it's following, and
	// still collides with the terrain (and everything else) beyond it.
	var _camIgnoreNodes = inVehicle ? array_concat([vehicleNode], wheelNodes) : [characterNode];

	var _hit = physicsWorld.raycast(_camPivot, _rayDir, _desiredOffsetLen, camOcclusionMask, _camIgnoreNodes);
	if (_hit != undefined)
	{
		_desiredDistance = max(_hit.distance - camCollisionPadding, camDistanceMin);
	}
}

var _distanceLerpSpeed =
	(_desiredDistance < camCurrentDistance) ? camObstructionLerpSpeed : camRecoveryLerpSpeed;
var _distanceBlend = clamp(DELTA_SECONDS * _distanceLerpSpeed, 0.0, 1.0);
camCurrentDistance = lerp(camCurrentDistance, _desiredDistance, _distanceBlend);
camCurrentDistance = clamp(camCurrentDistance, camDistanceMin, camDistanceTarget);

var _targetCam = new GM3D_Vec3(
	_camPivot.x + _camForward.x * camCurrentDistance,
	_camPivot.y + _camForward.y * camCurrentDistance,
	_camPivot.z + _camForward.z * camCurrentDistance
);

var _blend = clamp(DELTA_SECONDS * camSmooth, 0.0, 1.0);
camPosition.lerp(_targetCam, _blend);
camNode.setLocalPosition(camPosition);
