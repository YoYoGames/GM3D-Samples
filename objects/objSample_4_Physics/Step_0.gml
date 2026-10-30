// Apply mouselook while the right mouse button is held.
if (mouse_check_button(mb_right))
{
	var _yawDelta = window_mouse_get_delta_x() * lookSense;
	var _pitchDelta = window_mouse_get_delta_y() * lookSense;
	camComponent.updateMouselook(_yawDelta, _pitchDelta, -38.0, 75.0);
}

var _prevGroundState = playerGroundState;
var _isSteepGround = (_prevGroundState == GM3D_ECharacterGroundState.OnSteepGround);
var _isGrounded =
	_prevGroundState == GM3D_ECharacterGroundState.OnGround;

if (keyboard_check_pressed(ord("P")))
{
	physicsDebugDraw = !physicsDebugDraw;
	physicsWorld.setDebugDrawEnabled(physicsDebugDraw);
	audio_play_sound(sndClick, 0, false);
}

// Gather movement input relative to the camera's planar axes.
var _forwardInput = keyboard_check(ord("W")) - keyboard_check(ord("S"));
var _rightInput = keyboard_check(ord("D")) - keyboard_check(ord("A"));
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

var _moveDir = new GM3D_Vec3(
	-_forwardPlanar.x * _forwardInput + _rightPlanar.x * _rightInput,
	0.0,
	-_forwardPlanar.z * _forwardInput + _rightPlanar.z * _rightInput
);

var _moveLenSq = _moveDir.lengthSq();
if (_moveLenSq > 0.000001)
{
	_moveDir.normalize();
}

var _moveYaw = 0.0;
if (_moveLenSq > 0.000001)
{
	_moveYaw = radtodeg(arctan2(-_moveDir.x, -_moveDir.z)) + 180.0;
}

var _isSprintHeld = !keyboard_check(vk_shift);
var _control = _isSteepGround ? slopeSlideControl : (_isGrounded ? 1.0 : airControl);
var _horizontalSpeed = (_isSprintHeld ? runSpeed : walkSpeed) * _control;
var _jumpPressed = keyboard_check_pressed(vk_space);
var _didJump = false;

if (_jumpPressed)
{
	if (_isGrounded)
	{
		playerVerticalVel = jumpSpeed;
		jumpCount = 1;
		_didJump = true;
	}
	else if (jumpCount < maxJumpCount)
	{
		playerVerticalVel = (jumpCount == 0) ? jumpSpeed : doubleJumpSpeed;
		jumpCount += 1;
		_didJump = true;
	}
}

if (_didJump)
{
	// Do not let the stick-to-ground sweep reattach a jumping character.
	physicsWorld.setCharacterStickToGroundEnabled(playerNode, false);
}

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
	playerVerticalVel = max(playerVerticalVel, -35.0);
}

var _nextVelocity = new GM3D_Vec3(
	_moveDir.x * _horizontalSpeed,
	playerVerticalVel,
	_moveDir.z * _horizontalSpeed
);

// Move the elevator smoothly between its lower and upper stops.
platformPhase += DELTA_SECONDS * (2.0 * pi / 10.0);
platformTarget = -2.5 + 2.5 * cos(platformPhase);
physicsWorld.setConstraintMotorTargetPosition(platformConstraint, platformTarget);

// CharacterVirtual does not inherit the support body's velocity automatically.
// Add the actual support-body velocity while grounded so a moving platform carries the character along.
var _supportVelocity = new GM3D_Vec3();
if (_isGrounded && !_didJump)
{
	var _groundNode = physicsWorld.getCharacterGroundNode(playerNode);
	if (_groundNode != undefined)
	{
		_supportVelocity = physicsWorld.getLinearVelocity(_groundNode);
		_nextVelocity.add(_supportVelocity);
	}
}

if (_isSteepGround)
{
	var _groundNormal = physicsWorld.getCharacterGroundNormal(playerNode);
	if (_groundNormal != undefined)
	{
		var _normalLenSq = _groundNormal.lengthSq();
		if (_normalLenSq > 0.000001)
		{
			_groundNormal.normalize();
			var _slideSteepness = clamp(1.0 - _groundNormal.y, 0.0, 1.0);
			if (_slideSteepness > slopeSlideMinDownhillY)
			{
				// Project gravity onto the contact plane so steep surfaces slide down.
				var _slideDir = new GM3D_Vec3(
					_groundNormal.x * _groundNormal.y,
					-1.0 + _groundNormal.y * _groundNormal.y,
					_groundNormal.z * _groundNormal.y
				);
				var _slideLenSq = _slideDir.lengthSq();
				if (_slideLenSq > 0.000001)
				{
					_slideDir.normalize();
					var _slideSpeed = slopeSlideSpeed * _slideSteepness;
					_nextVelocity.addScaledVector(_slideDir, _slideSpeed);
				}
			}
		}
	}
}

physicsWorld.setCharacterVelocity(playerNode, _nextVelocity);

if (avatarRoot != undefined && _moveLenSq > 0.000001)
{
	var _avatarRot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_moveYaw));
	avatarRoot.setLocalRotation(_avatarRot.normalizeSafe(0.000001));
}

// Advance scene graph, step fixed physics, then generate render interpolation.
scene.update(DELTA_SECONDS);
physicsWorld.step(DELTA_SECONDS);
physicsWorld.interpolateForRender();

playerGroundState = physicsWorld.getCharacterGroundState(playerNode);
var _groundedNow =
	playerGroundState == GM3D_ECharacterGroundState.OnGround;
var _currentGroundNode = physicsWorld.getCharacterGroundNode(playerNode);
var _onElevatorNow =
	_currentGroundNode != undefined &&
	_currentGroundNode.name == platformNode.name;
var _elevatorMotionLostSupport =
	wasOnElevator &&
	!_onElevatorNow &&
	!_didJump;
var _animationGrounded = _groundedNow || _elevatorMotionLostSupport;
wasOnElevator = _onElevatorNow;

if (_groundedNow)
{
	physicsWorld.setCharacterStickToGroundEnabled(playerNode, true);

	if (!_isGrounded || playerVerticalVel <= 0.0)
	{
		jumpCount = 0;
	}

	if (playerVerticalVel < 0.0)
	{
		playerVerticalVel = 0.0;
	}
}

playerVel = physicsWorld.getCharacterVelocity(playerNode);

// Jolt clips upward velocity when the capsule hits a platform underside.
// Clear the script-side jump velocity as well, otherwise it is re-issued every frame.
if (playerVerticalVel > 0.0 && playerVel.y <= 0.05)
{
	var _contacts = physicsWorld.getCharacterContacts(playerNode);
	for (var _contactIdx = 0; _contactIdx < array_length(_contacts); ++_contactIdx)
	{
		if (_contacts[_contactIdx].normal.y < -0.5)
		{
			playerVerticalVel = 0.0;
			avatarWasAscending = false;
			break;
		}
	}
}

if (avatarAnimComp != undefined)
{
	// Exclude support-body motion from animation state and playback speed.
	var _relativePlayerVelocity = playerVel.clone().sub(_supportVelocity);
	var _speedPlanar = sqrt(
		_relativePlayerVelocity.x * _relativePlayerVelocity.x
		+ _relativePlayerVelocity.z * _relativePlayerVelocity.z
	);
	var _isMoving = _speedPlanar > 0.25;
	var _isSprinting = _animationGrounded && _isMoving && _isSprintHeld;
	var _isAscending =
			(!_animationGrounded) &&
			(_didJump || avatarWasAscending) &&
			(_relativePlayerVelocity.y > 0.05);
	var _isFalling =
			(!_animationGrounded) &&
			!_didJump &&
			(_relativePlayerVelocity.y <= 0.0);

	var _targetAnim = avatarIdleAnim;
	if (_animationGrounded)
	{
		if (_isMoving)
		{
			_targetAnim = (_isSprinting && avatarSprintAnim >= 0) ? avatarSprintAnim : avatarRunAnim;
		}
	}
	else if (_isFalling && avatarFallAnim >= 0)
	{
		_targetAnim = avatarFallAnim;
	}
	else if (_isAscending && avatarJumpAnim >= 0)
	{
		_targetAnim = avatarJumpAnim;
	}

	if (_targetAnim != avatarAnimCurrent)
	{
		avatarAnimComp.setTime(0.0);
		avatarAnimComp.play(_targetAnim, _targetAnim != avatarJumpAnim);
		avatarAnimCurrent = _targetAnim;
	}

	if (_targetAnim == avatarJumpAnim || _targetAnim == avatarFallAnim)
	{
		avatarAnimComp.setSpeed(1.0);
	}
	else if (_targetAnim == avatarSprintAnim)
	{
		avatarAnimComp.setSpeed(clamp(_speedPlanar / max(runSpeed, 0.001), 1.0, 2.2));
	}
	else
	{
		avatarAnimComp.setSpeed(clamp(_speedPlanar / max(walkSpeed, 0.001), 0.7, 1.6));
	}

	avatarWasAscending = _isAscending;
}

// Update third-person follow camera with simple occlusion handling.
var _playerPos = playerNode.getWorldPosition();
var _camForward = camNode.getLocalForward();

var _camPivot = new GM3D_Vec3(
	_playerPos.x,
	_playerPos.y + camHeight,
	_playerPos.z
);

var _desiredDistance = camDistance;
var _desiredOffset = new GM3D_Vec3(
	_camForward.x * camDistance,
	_camForward.y * camDistance,
	_camForward.z * camDistance
);

var _desiredOffsetLen = _desiredOffset.length();
if (_desiredOffsetLen > 0.000001)
{
	var _rayDir = _desiredOffset.clone();
	_rayDir.normalize();

	var _hit = physicsWorld.raycast(_camPivot, _rayDir, _desiredOffsetLen, camOcclusionMask);
	if (_hit != undefined)
	{
		_desiredDistance = max(_hit.distance - camCollisionPadding, camMinDistance);
	}
}

var _distanceLerpSpeed =
	(_desiredDistance < camCurrentDistance) ? camObstructionLerpSpeed : camRecoveryLerpSpeed;
var _distanceBlend = clamp(DELTA_SECONDS * _distanceLerpSpeed, 0.0, 1.0);
camCurrentDistance = lerp(camCurrentDistance, _desiredDistance, _distanceBlend);
camCurrentDistance = clamp(camCurrentDistance, camMinDistance, camDistance);

var _targetCam = new GM3D_Vec3(
	_camPivot.x + _camForward.x * camCurrentDistance,
	_camPivot.y + _camForward.y * camCurrentDistance,
	_camPivot.z + _camForward.z * camCurrentDistance
);

var _blend = clamp(DELTA_SECONDS * camSmooth, 0.0, 1.0);
camPosition.lerp(_targetCam, _blend);
camNode.setLocalPosition(camPosition);
