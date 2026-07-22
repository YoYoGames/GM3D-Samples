// Lock cursor while aiming and drive look from raw mouse delta.
var _aiming = mouse_check_button(mb_right);
window_mouse_set_locked(_aiming);
if (_aiming)
{
	var _yawDelta = window_mouse_get_delta_x() * lookSense;
	camComponent.updateMouselook(
		_yawDelta,
		window_mouse_get_delta_y() * lookSense,
		camMinPitch,
		camMaxPitch
	);
}

if (keyboard_check_pressed(ord("P")))
{
	physicsDebugDraw = !physicsDebugDraw;
	physicsWorld.setDebugDrawEnabled(physicsDebugDraw);
	audio_play_sound(sndClick, 0, false);
}

// Fire, reload, and cooldown management.
if (fireCooldown > 0.0)
{
	fireCooldown = max(fireCooldown - DELTA_SECONDS, 0.0);
}
if (reloadTimer > 0.0)
{
	reloadTimer = max(reloadTimer - DELTA_SECONDS, 0.0);
	if (reloadTimer <= 0.0)
	{
		isReloading = false;

		var _need = ammoClipSize - ammoInMag;
		if (_need > 0 && ammoReserve > 0)
		{
			var _toLoad = min(_need, ammoReserve);
			ammoInMag += _toLoad;
			ammoReserve -= _toLoad;
		}
	}
}

var _wantReload = keyboard_check_pressed(ord("R"));
if (_wantReload && !isReloading && ammoInMag < ammoClipSize && ammoReserve > 0)
{
	isReloading = true;
	reloadTimer = reloadDuration;
	audio_play_sound(sndHover, 0, false);
}

var _firedThisFrame = false;
var _fireHeld = mouse_check_button(mb_left);
if (
	_fireHeld
	&& !isReloading
	&& fireCooldown <= 0.0
	&& ammoInMag > 0
)
{
	ammoInMag -= 1;
	shotsFired += 1;
	fireCooldown = fireInterval;
	weaponRecoil = 1.0;
	_firedThisFrame = true;
	audio_play_sound(sndClick, 0, false);

	var _shootRay = camComponent.screenPointToRay(new GM3D_Vec2(0.5, 0.5));
	var _eyePos = _shootRay.origin;
	var _shootDir = _shootRay.direction;

	var _slotIndex = -1;
	var _impactPoint = undefined;
	var _hit = physicsWorld.raycast(_eyePos, _shootDir, shootDistance, shootMask, [playerNode]);
	if (_hit != undefined && _hit.node != undefined)
	{
		_slotIndex = resolveTargetSlotFromNode(_hit.node);
		_impactPoint = _hit.point;
	}

	if (_slotIndex >= 0)
	{
		destroyTargetSlot(_slotIndex, true, _impactPoint, _shootDir);

		shotsHit += 1;
		targetsDestroyed += 1;
		comboCount += 1;
		comboTimer = comboWindow;

		var _comboBonus = max(comboCount - 1, 0) * 5;
		score += 50 + _comboBonus;
	}
}

if (!_firedThisFrame && mouse_check_button_pressed(mb_left) && ammoInMag <= 0 && ammoReserve > 0)
{
	isReloading = true;
	reloadTimer = reloadDuration;
	audio_play_sound(sndHover, 0, false);
}

if (comboTimer > 0.0)
{
	comboTimer -= DELTA_SECONDS;
	if (comboTimer <= 0.0)
	{
		comboTimer = 0.0;
		comboCount = 0;
	}
}

// Gather movement input relative to camera yaw.
var _forwardInput = keyboard_check(ord("W")) - keyboard_check(ord("S"));
var _rightInput = keyboard_check(ord("D")) - keyboard_check(ord("A"));
var _forward = camNode.getLocalForward();
var _forwardPlanar = new GM3D_Vec3(_forward.x, 0.0, _forward.z);
if (_forwardPlanar.lengthSq() <= 0.000001)
{
	_forwardPlanar.set(0.0, 0.0, 1.0);
}
else
{
	_forwardPlanar.normalize();
}

var _right = camNode.getLocalRight();
var _rightPlanar = new GM3D_Vec3(_right.x, 0.0, _right.z);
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

var _prevGroundState = playerGroundState;
var _isGrounded =
	(_prevGroundState == GM3D_ECharacterGroundState.OnGround)
	|| (_prevGroundState == GM3D_ECharacterGroundState.NotSupported);

var _isSprinting = keyboard_check(vk_shift);
var _horizontalSpeed = (_isSprinting ? moveRunSpeed : moveWalkSpeed);
if (!_isGrounded)
{
	_horizontalSpeed *= moveAirControl;
}

if (keyboard_check_pressed(vk_space) && _isGrounded)
{
	playerVerticalVel = jumpSpeed;
	_isGrounded = false;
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
	playerVerticalVel = max(playerVerticalVel - 9.81 * DELTA_SECONDS, -35.0);
}

var _desiredVelocity = new GM3D_Vec3(
	_moveDir.x * _horizontalSpeed,
	playerVerticalVel,
	_moveDir.z * _horizontalSpeed
);
physicsWorld.setCharacterVelocity(playerNode, _desiredVelocity);

// Animate target movement and pickup float/spin before the simulation step.
for (var _targetIdx = 0; _targetIdx < array_length(targetSlots); ++_targetIdx)
{
	var _slot = targetSlots[_targetIdx];
	if (_slot.isActive && _slot.node != undefined)
	{
		_slot.phase += DELTA_SECONDS * _slot.speed;

		var _slide = 0.0;
		var _lift = 0.0;
		switch (_slot.moveMode)
		{
		case 1:
			_slide = sin(_slot.phase * 2.0) * _slot.slideAmp;
			break;
		case 2:
			_lift = sin(_slot.phase * 2.2) * _slot.liftAmp;
			break;
		default:
			break;
		}

		var _nextPos = new GM3D_Vec3(
			_slot.basePos.x + _slide,
			_slot.basePos.y + _lift,
			_slot.basePos.z
		);
		var _nextRot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), targetFacingYaw);
		_slot.node.setLocalPosition(_nextPos);
		_slot.node.setLocalRotation(_nextRot.normalizeSafe(0.000001));

		targetSlots[_targetIdx] = _slot;
	}
	else
	{
		_slot.respawnTimer -= DELTA_SECONDS;
		if (_slot.respawnTimer <= 0.0)
		{
			spawnTargetSlot(_targetIdx);
		}
		else
		{
			targetSlots[_targetIdx] = _slot;
		}
	}
}

for (var _ammoIdx = 0; _ammoIdx < array_length(ammoSlots); ++_ammoIdx)
{
	var _slot = ammoSlots[_ammoIdx];
	if (_slot.isActive && _slot.node != undefined)
	{
		_slot.spin += DELTA_SECONDS * 2.4;
		var _floatY = sin(_slot.spin * 1.8) * 0.08;
		var _basePos = _slot.basePos;
		var _nextPos = new GM3D_Vec3(_basePos.x, _basePos.y + 0.16 + _floatY, _basePos.z);
		var _nextRot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), _slot.spin * 2.0);
		_slot.node.setLocalPosition(_nextPos);
		_slot.node.setLocalRotation(_nextRot.normalizeSafe(0.000001));
		physicsWorld.setBodyPositionRotation(
			_slot.node,
			_nextPos,
			_nextRot.normalizeSafe(0.000001),
			false
		);
		ammoSlots[_ammoIdx] = _slot;
	}
	else
	{
		_slot.respawnTimer -= DELTA_SECONDS;
		if (_slot.respawnTimer <= 0.0)
		{
			spawnAmmoPickupSlot(_ammoIdx);
		}
		else
		{
			ammoSlots[_ammoIdx] = _slot;
		}
	}
}

// Advance scene, run fixed-step simulation, then build render interpolation.
scene.update(DELTA_SECONDS);
physicsWorld.step(DELTA_SECONDS);
physicsWorld.interpolateForRender();

playerGroundState = physicsWorld.getCharacterGroundState(playerNode);
var _groundedNow =
	(playerGroundState == GM3D_ECharacterGroundState.OnGround)
	|| (playerGroundState == GM3D_ECharacterGroundState.NotSupported);

if (_groundedNow && playerVerticalVel < 0.0)
{
	playerVerticalVel = 0.0;
}

playerVel = physicsWorld.getCharacterVelocity(playerNode);

// Maintain camera and weapon pose.
var _playerPos = playerNode.getWorldPosition();
var _speedPlanar = sqrt(playerVel.x * playerVel.x + playerVel.z * playerVel.z);
if (_groundedNow && _speedPlanar > 0.2)
{
	camBobTime += DELTA_SECONDS * (_isSprinting ? 16.0 : 12.0);
}
else
{
	camBobTime += DELTA_SECONDS * 6.0;
}

var _bob = sin(camBobTime) * camBobAmount * clamp(_speedPlanar / moveRunSpeed, 0.0, 1.0);
var _camTarget = new GM3D_Vec3(
	_playerPos.x,
	_playerPos.y + camEyeHeight + _bob,
	_playerPos.z
);
camPosition.lerp(_camTarget, clamp(DELTA_SECONDS * camSmooth, 0.0, 1.0));
camNode.setLocalPosition(camPosition);

weaponRecoil = max(weaponRecoil - DELTA_SECONDS * 8.0, 0.0);
weaponBobTime += DELTA_SECONDS * (_speedPlanar > 0.2 ? 14.0 : 4.5);

var _weaponOffsetX = sin(weaponBobTime) * 0.012 * clamp(_speedPlanar / moveRunSpeed, 0.0, 1.0);
var _weaponOffsetY = abs(cos(weaponBobTime * 1.2)) * 0.010 * clamp(_speedPlanar / moveRunSpeed, 0.0, 1.0);
var _weaponPos = new GM3D_Vec3(
	weaponBasePos.x + _weaponOffsetX,
	weaponBasePos.y - weaponRecoil * 0.05 + _weaponOffsetY,
	weaponBasePos.z - weaponRecoil * 0.10
);
weaponNode.setLocalPosition(_weaponPos);

var _weaponPitch = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.right(), degtorad(weaponRecoil * 12.0));
weaponNode.setLocalRotation(_weaponPitch.normalizeSafe(0.000001));

// Decay temporary hit FX nodes.
for (var _fxIdx = array_length(fxBursts) - 1; _fxIdx >= 0; --_fxIdx)
{
	var _fx = fxBursts[_fxIdx];
	_fx.ttl -= DELTA_SECONDS;
	if (_fx.ttl <= 0.0)
	{
		if (_fx.node != undefined)
		{
			if (_fx.hasPhysics)
			{
				physicsWorld.removeNode(_fx.node);
			}
			_fx.node.destroy(true);
		}
		array_delete(fxBursts, _fxIdx, 1);
	}
	else
	{
		fxBursts[_fxIdx] = _fx;
	}
}
