// Toggle the whole navigation debug pass and its individual layers.
if (keyboard_check_pressed(ord("N")))
{
	navDebugVisible = !navDebugVisible;
	if (navigationWorld != undefined)
	{
		navigationWorld.setDebugQueryRecordingEnabled(navDebugVisible);
	}
}
if (keyboard_check_pressed(ord("Q")))
{
	navDrawPolygons = !navDrawPolygons;
}
if (keyboard_check_pressed(ord("E")))
{
	navDrawEdges = !navDrawEdges;
}
if (keyboard_check_pressed(ord("P")))
{
	navDrawPaths = !navDrawPaths;
}
if (keyboard_check_pressed(ord("T")))
{
	navDepthTest = !navDepthTest;
}

var _navigationDebugEnabled = navDebugVisible && navMesh != undefined;
scene.setNavMeshDebugSettings({
	enabled : _navigationDebugEnabled,
	drawPolygons : navDrawPolygons,
	drawEdges : navDrawEdges,
	drawQueryPoints : true,
	drawProjectedPoints : true,
	drawAgentTargets : true,
	drawDesiredVelocities : true,
	drawPaths : navDrawPaths,
	depthTestEnabled : navDepthTest,
	polygonAlpha : 0.28
});

// Select a destination by clicking the terrain. Camera screen coordinates are
// normalized within the active camera viewport before constructing the ray.
if (mouse_check_button_pressed(mb_left))
{
	var _screenRect = camComponent.getScreenRect();
	var _guiWidth = max(display_get_gui_width(), 1.0);
	var _guiHeight = max(display_get_gui_height(), 1.0);
	var _viewportWidth = max(_screenRect[2] * _guiWidth, 1.0);
	var _viewportHeight = max(_screenRect[3] * _guiHeight, 1.0);
	var _screenPosition = new GM3D_Vec2(
		(window_mouse_get_x() - _screenRect[0] * _guiWidth) / _viewportWidth,
		(window_mouse_get_y() - _screenRect[1] * _guiHeight) / _viewportHeight
	);

	if (_screenPosition.x >= 0.0 && _screenPosition.x <= 1.0
		&& _screenPosition.y >= 0.0 && _screenPosition.y <= 1.0)
	{
		var _clickRay = camComponent.screenPointToRay(_screenPosition);
		var _clickHit = physicsWorld.raycast(
			_clickRay.origin,
			_clickRay.direction,
			250.0,
			camOcclusionMask
		);
		if (_clickHit != undefined && _clickHit.point != undefined)
		{
			var _clickedPosition = _clickHit.point;
			_clickedPosition.y = terrainComponent.getHeightAtWorld(
				_clickedPosition.x,
				_clickedPosition.z
			);
			goalNode.setLocalPosition(_clickedPosition);
			if (navigationComponent != undefined)
			{
				navigationWorld.requestTarget(navigationComponent, _clickedPosition);
			}
		}
	}
}

if (navigationComponent != undefined)
{
	navigationWorld.setSettings(navigationComponent, {
		speed : keyboard_check(vk_shift) ? navigationPlayerRunSpeed : navigationPlayerWalkSpeed,
		acceleration : 8.0,
		deceleration : 10.0,
		stoppingDistance : 0.2,
		agentRadius : 0.5,
		agentHeight : 1.8,
		repathDistance : 0.25,
		repathInterval : 0.15,
		stuckTimeout : 1.0,
		minimumProgressDistance : 0.02,
		cornerLookaheadDistance : 0.35,
		movementMode : GM3D_ENavigationMovementMode.Transform
	});
}

scene.update(DELTA_SECONDS);
if (navigationWorld != undefined)
{
	navigationWorld.update(DELTA_SECONDS);
}

navigationMoving = false;
if (navigationComponent != undefined)
{
	var _nativeStatus = navigationComponent.getStatus();
	var _nativeState = _nativeStatus.state;
	var _nativeVelocity = _nativeStatus.desiredVelocity;
	navigationMoving = _nativeState == GM3D_ENavigationState.FollowingPath
		&& _nativeVelocity.lengthSq() > 0.0001;
	navigationPlayerSpeed = keyboard_check(vk_shift) ? navigationPlayerRunSpeed : navigationPlayerWalkSpeed;
	navStatusText = "Navigation: " + string(_nativeState);
	if (characterVisualRoot != undefined && navigationMoving)
	{
		var _nativeDirection = _nativeStatus.movementDirection;
		var _nativeYaw = radtodeg(arctan2(-_nativeDirection.x, -_nativeDirection.z)) + 180.0;
		var _targetRotation = GM3D_Quaternion.fromAxisAngle(
			GM3D_Vec3.up(), degtorad(_nativeYaw)
		).normalizeSafe(0.000001);
		var _currentRotation = characterVisualRoot.getLocalRotation();
		_currentRotation.slerp(_targetRotation, clamp(DELTA_SECONDS * 10.0, 0.0, 1.0));
		characterVisualRoot.setLocalRotation(_currentRotation);
	}
	var _nativePosition = agentNode.getWorldPosition();
	_nativePosition.y = terrainComponent.getHeightAtWorld(
		_nativePosition.x, _nativePosition.z
	) + navigationGroundOffset;
	agentNode.setLocalPosition(_nativePosition);
}

for (var _wandererIdx = 0; _wandererIdx < array_length(navigationWanderers); ++_wandererIdx)
{
	var _wanderer = navigationWanderers[_wandererIdx];
	if (_wanderer.node == undefined || _wanderer.component == undefined)
	{
		continue;
	}
	var _wandererStatus = _wanderer.component.getStatus();
	var _wandererState = _wandererStatus.state;
	var _wandererPosition = _wanderer.node.getWorldPosition();
	var _nextWandererTarget = undefined;
	if (_wandererState == GM3D_ENavigationState.Arrived)
	{
		_nextWandererTarget = navigationPickRandomPoint(
			_wandererPosition,
			4.0,
			18.0,
			undefined,
			0.0
		);
		if (_nextWandererTarget != undefined)
		{
			if (!navigationWorld.requestTarget(_wanderer.component, _nextWandererTarget))
			{
				show_debug_message("Navigation sample rejected a new wandering destination.");
			}
		}
		_wanderer.retryTimer = 0.0;
	}
	else if (_wandererState == GM3D_ENavigationState.Blocked
		|| _wandererState == GM3D_ENavigationState.Stuck
		|| _wandererState == GM3D_ENavigationState.NoPath)
	{
		_wanderer.retryTimer += DELTA_SECONDS;
		if (_wanderer.retryTimer >= 1.5)
		{
			_nextWandererTarget = navigationPickRandomPoint(
				_wandererPosition,
				4.0,
				18.0,
				undefined,
				0.0
			);
			if (_nextWandererTarget != undefined)
			{
				if (!navigationWorld.requestTarget(_wanderer.component, _nextWandererTarget))
				{
					show_debug_message("Navigation sample rejected a recovery destination.");
				}
			}
			_wanderer.retryTimer = 0.0;
		}
	}
	else
	{
		_wanderer.retryTimer = 0.0;
	}

	_wandererPosition.y = terrainComponent.getHeightAtWorld(
		_wandererPosition.x,
		_wandererPosition.z
	) + navigationGroundOffset;
	_wanderer.node.setLocalPosition(_wandererPosition);

	var _wandererVelocity = _wandererStatus.desiredVelocity;
	var _wandererMoving = _wandererState == GM3D_ENavigationState.FollowingPath
		&& _wandererVelocity.lengthSq() > 0.0001;
	if (_wanderer.visualRoot != undefined && _wandererMoving)
	{
		var _wandererDirection = _wandererStatus.movementDirection;
		var _wandererYaw = radtodeg(arctan2(-_wandererDirection.x, -_wandererDirection.z)) + 180.0;
		var _wandererTargetRotation = GM3D_Quaternion.fromAxisAngle(
			GM3D_Vec3.up(), degtorad(_wandererYaw)
		).normalizeSafe(0.000001);
		var _wandererCurrentRotation = _wanderer.visualRoot.getLocalRotation();
		_wandererCurrentRotation.slerp(
			_wandererTargetRotation, clamp(DELTA_SECONDS * 10.0, 0.0, 1.0)
		);
		_wanderer.visualRoot.setLocalRotation(_wandererCurrentRotation);
	}

	if (_wanderer.animation != undefined && assetCharacter.animationCount > 0)
	{
		var _wandererAnimation = _wandererMoving ? avatarWalkAnim : avatarIdleAnim;
		if (_wandererAnimation != _wanderer.currentAnimation)
		{
			_wanderer.animation.setTime(0.0);
			_wanderer.animation.play(_wandererAnimation, true);
			_wanderer.currentAnimation = _wandererAnimation;
		}

		if (_wandererMoving)
		{
			_wanderer.animation.setSpeed(_wanderer.speed / max(navigationWandererBaseSpeed, 0.001));
		}
		else
		{
			_wanderer.animation.setSpeed(1.0);
		}
	}
}
// Follow the character from a fixed Diablo-style world angle. Zoom changes
// both distance and pitch so close and far views feel naturally curved.
if (mouse_wheel_up())
{
	camZoomTarget = max(0.0, camZoomTarget - camZoomStep);
}
if (mouse_wheel_down())
{
	camZoomTarget = min(1.0, camZoomTarget + camZoomStep);
}
camZoomCurrent = lerp(camZoomCurrent, camZoomTarget, clamp(DELTA_SECONDS * 8.0, 0.0, 1.0));

var _focusPosition = agentNode.getWorldPosition();
var _focusPivot = new GM3D_Vec3(
	_focusPosition.x,
	_focusPosition.y + 1.0,
	_focusPosition.z
);
var _zoomDistance = lerp(camDistanceMin, camDistanceMax, camZoomCurrent);
var _zoomPitch = degtorad(lerp(camClosePitch, camFarPitch, camZoomCurrent));
var _fixedYaw = degtorad(camFixedYaw);
var _horizontalDistance = cos(_zoomPitch) * _zoomDistance;
var _cameraOffset = new GM3D_Vec3(
	sin(_fixedYaw) * _horizontalDistance,
	sin(_zoomPitch) * _zoomDistance,
	cos(_fixedYaw) * _horizontalDistance
);

var _desiredDistance = _zoomDistance;
var _cameraRay = _cameraOffset.clone();
if (_cameraRay.lengthSq() > 0.000001)
{
	_cameraRay.normalize();
	var _cameraHit = physicsWorld.raycast(
		_focusPivot,
		_cameraRay,
		_zoomDistance,
		camOcclusionMask,
		[agentNode]
	);
	if (_cameraHit != undefined && _cameraHit.distance > 0.0)
	{
		_desiredDistance = max(camDistanceMin * 0.4, _cameraHit.distance - camCollisionPadding);
	}
}

var _distanceSpeed = (_desiredDistance < camCurrentDistance)
	? camObstructionLerpSpeed
	: camRecoveryLerpSpeed;
camCurrentDistance = lerp(
	camCurrentDistance,
	_desiredDistance,
	clamp(DELTA_SECONDS * _distanceSpeed, 0.0, 1.0)
);
camCurrentDistance = clamp(camCurrentDistance, camDistanceMin * 0.4, camDistanceMax);

var _finalHorizontalDistance = cos(_zoomPitch) * camCurrentDistance;
var _targetCameraPosition = new GM3D_Vec3(
	_focusPivot.x + sin(_fixedYaw) * _finalHorizontalDistance,
	_focusPivot.y + sin(_zoomPitch) * camCurrentDistance,
	_focusPivot.z + cos(_fixedYaw) * _finalHorizontalDistance
);
camPosition.lerp(_targetCameraPosition, clamp(DELTA_SECONDS * camSmooth, 0.0, 1.0));
camNode.setLocalPosition(camPosition);
var _lookDirection = (new GM3D_Vec3()).subVectors(camPosition, _focusPivot);
if (_lookDirection.lengthSq() > 0.000001)
{
	camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_lookDirection));
}

// Keep the character animation synchronized with navigation movement.
if (avatarAnimComp != undefined)
{
	var _targetAnimation = avatarIdleAnim;
	if (navigationMoving)
	{
		_targetAnimation = keyboard_check(vk_shift) ? avatarRunAnim : avatarWalkAnim;
	}

	if (_targetAnimation != avatarAnimCurrent)
	{
		avatarAnimComp.setTime(0.0);
		avatarAnimComp.play(_targetAnimation, true);
		avatarAnimCurrent = _targetAnimation;
	}

	if (navigationMoving)
	{
		avatarAnimComp.setSpeed(navigationPlayerSpeed / max(navigationPlayerWalkSpeed, 0.001));
	}
	else
	{
		avatarAnimComp.setSpeed(1.0);
	}
}
