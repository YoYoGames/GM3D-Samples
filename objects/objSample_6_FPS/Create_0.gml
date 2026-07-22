////////////////////////////////////////////////////////////////////////////////
//
// This sample showcases a compact first-person target range built from the
// Kenney blaster kit assets.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

sampleTitle = "Mini FPS Range";
sampleDesc = "Shooting range with moving targets and ammo pick-ups";

// Core camera and movement tuning.
lookSense = 0.17;
camMinPitch = -70.0;
camMaxPitch = 75.0;
camEyeHeight = 1.45;
camBobTime = 0.0;
camBobAmount = 0.035;
camSmooth = 18.0;
camPosition = new GM3D_Vec3(0.0, camEyeHeight, 0.0);

moveWalkSpeed = 4.8;
moveRunSpeed = 6.6;
moveAirControl = 0.4;
jumpSpeed = 5.0;
playerGroundState = GM3D_ECharacterGroundState.InAir;
playerVerticalVel = 0.0;
playerVel = new GM3D_Vec3();

// Weapon and ammo state.
ammoClipSize = 12;
ammoInMag = ammoClipSize;
ammoReserve = 36;
ammoReserveCap = 96;
ammoPickupAmount = 18;
ammoCollected = 0;

fireInterval = 0.14;
fireCooldown = 0.0;
shootDistance = 95.0;
shootMask = GM3D_EPhysicsLayer.Default | GM3D_EPhysicsLayer.Static;

reloadDuration = 0.55;
reloadTimer = 0.0;
isReloading = false;

weaponBasePos = new GM3D_Vec3(0.32, -0.26, -0.58);
weaponRecoil = 0.0;
weaponBobTime = 0.0;

weaponOffsetRight = 0.26;
weaponOffsetUp = -0.20;
weaponOffsetForward = 0.52;

// Game score state.
score = 0;
shotsFired = 0;
shotsHit = 0;
targetsDestroyed = 0;
comboCount = 0;
comboTimer = 0.0;
comboWindow = 1.5;

// Runtime collections for targets, pickups, and short-lived hit effects.
targetSlots = [];
targetNodeNameToIndex = {};
ammoSlots = [];
ammoNodeNameToIndex = {};
fxBursts = [];

ammoRespawnMin = 10.0;
ammoRespawnMax = 15.0;
physicsWorldReady = false;
physicsDebugDraw = false;
targetFacingYaw = pi * 0.5;

// Load blaster-kit assets.
assetBlaster = loadScene("kenney_blaster-kit_2.1/blaster-h.glb");
assetCrateSmall = loadScene("kenney_blaster-kit_2.1/crate-small.glb");
assetCrateMedium = loadScene("kenney_blaster-kit_2.1/crate-medium.glb");
assetCrateWide = loadScene("kenney_blaster-kit_2.1/crate-wide.glb");
assetTargetLarge = loadScene("kenney_blaster-kit_2.1/target-large.glb");
assetTargetFragLarge = loadScene("kenney_blaster-kit_2.1/target-fragment-large.glb");
assetSmoke = loadScene("kenney_blaster-kit_2.1/smoke.glb");

boundsBlaster = (assetBlaster != undefined) ? assetBlaster.getBoundingBox() : undefined;
boundsCrateSmall = (assetCrateSmall != undefined) ? assetCrateSmall.getBoundingBox() : undefined;
boundsCrateMedium = (assetCrateMedium != undefined) ? assetCrateMedium.getBoundingBox() : undefined;
boundsCrateWide = (assetCrateWide != undefined) ? assetCrateWide.getBoundingBox() : undefined;
boundsTargetLarge = (assetTargetLarge != undefined) ? assetTargetLarge.getBoundingBox() : undefined;
boundsTargetFragLarge = (assetTargetFragLarge != undefined) ? assetTargetFragLarge.getBoundingBox() : undefined;

// Scene camera and atmosphere setup.
var _camera = createCamera(scene, "fpsCamera");
camNode = _camera.node;
camComponent = _camera.component;
camComponent.setFar(500.0);

createDirLight(
	scene,
	"fpsSun",
	new GM3D_Vec3(0.38, 0.84, 0.34),
	c_white
);

var _env = createEnvVolume(
	scene,
	"fpsEnv",
	new GM3D_Vec3(60000.0),
	make_colour_rgb(92, 108, 124)
);
_env.component.setFogEnabled(true);
_env.component.setFogColor(make_colour_rgb(116, 134, 154));
_env.component.setFogStart(30.0);
_env.component.setFogEnd(180.0);

// Physics world setup.
physicsWorld = new GM3D_PhysicsWorld(scene, {
	maxBodies : 768,
	fixedTimeStep : 1.0 / 60.0,
	maxSubSteps : 4,
});
physicsWorld.setGravity(new GM3D_Vec3(0.0, -9.81, 0.0));
physicsWorld.setDebugDrawEnabled(physicsDebugDraw);

////////////////////////////////////////////////////////////////////////////
// Local gameplay helpers

resolveTargetSlotFromNode = function (_hitNode)
{
	var _scan = _hitNode;
	for (var _depth = 0; _depth < 32; ++_depth)
	{
		if (_scan == undefined)
		{
			break;
		}

		var _scanName = _scan.name;
		if (variable_struct_exists(targetNodeNameToIndex, _scanName))
		{
			var _slotIndex = targetNodeNameToIndex[$ _scanName];
			if (is_real(_slotIndex))
			{
				return floor(_slotIndex);
			}
		}

		_scan = _scan.parent;
	}

	return -1;
};

spawnTargetDebrisBurst = function (_origin, _impactDir)
{
	var _fragAsset = assetTargetFragLarge;
	if (_fragAsset == undefined)
	{
		return;
	}

	var _fragBounds = boundsTargetFragLarge;
	var _pieceCount = 7;
	var _baseScale = 1.38;
	var _baseImpulse = 2.9;

	var _shotDir = _impactDir;
	if (_shotDir == undefined || _shotDir.lengthSq() <= 0.000001)
	{
		_shotDir = new GM3D_Vec3(0.0, 0.0, -1.0);
	}
	else
	{
		_shotDir = _shotDir.clone();
		_shotDir.normalize();
	}

	for (var _pieceIdx = 0; _pieceIdx < _pieceCount; ++_pieceIdx)
	{
		var _jitter = new GM3D_Vec3(
			random_range(-0.10, 0.10),
			random_range(-0.10, 0.10),
			random_range(-0.10, 0.10)
		);
		var _spawnPos = new GM3D_Vec3(
			_origin.x + _jitter.x,
			_origin.y + _jitter.y,
			_origin.z + _jitter.z
		);

		var _node = scene.createNode("fpsDebris");
		_node.setLocalPosition(_spawnPos);

		var _visualRoot = _fragAsset.spawnInto(scene, _node);
		if (_visualRoot != undefined)
		{
			var _pieceScale = _baseScale * random_range(0.84, 1.20);
			var _offset = new GM3D_Vec3();
			if (_fragBounds != undefined)
			{
				var _boundsMin = _fragBounds.min;
				var _boundsMax = _fragBounds.max;
				_offset = new GM3D_Vec3(
					-(_boundsMin.x + _boundsMax.x) * 0.5 * _pieceScale,
					-(_boundsMin.y + _boundsMax.y) * 0.5 * _pieceScale,
					-(_boundsMin.z + _boundsMax.z) * 0.5 * _pieceScale
				);
			}

			_visualRoot.setLocalPosition(_offset);
			_visualRoot.setLocalScale(new GM3D_Vec3(_pieceScale));

			var _yaw = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(random(360.0)));
			_visualRoot.setLocalRotation(_yaw.normalizeSafe(0.000001));
		}

		var _body = new GM3D_PhysicsBodyComponent();
		_body.setMotionType(GM3D_EPhysicsMotionType.Dynamic);
		_body.setLayer(GM3D_EPhysicsLayer.Debris);
		_body.setMass(random_range(0.25, 0.55));
		_body.setLinearDamping(0.10);
		_body.setAngularDamping(0.12);
		_body.setStartAwake(true);

		var _shape = new GM3D_PhysicsShapeComponent();
		_shape.setShapeType(GM3D_EPhysicsShapeType.ConvexHull);
		_shape.setFriction(0.50);
		_shape.setRestitution(0.26);

		_node.addComponent(_body);
		_node.addComponent(_shape);

		scene.update(0.0);
		physicsWorld.addNode(_node);

		var _blastDir = new GM3D_Vec3(
			_shotDir.x * random_range(0.75, 1.20) + random_range(-0.45, 0.45),
			random_range(0.20, 0.95),
			_shotDir.z * random_range(0.75, 1.20) + random_range(-0.45, 0.45)
		);
		if (_blastDir.lengthSq() <= 0.000001)
		{
			_blastDir.set(0.0, 1.0, 0.0);
		}
		else
		{
			_blastDir.normalize();
		}

		var _impulseMag = _baseImpulse * random_range(0.80, 1.25);
		physicsWorld.addLinearImpulse(
			_node,
			new GM3D_Vec3(
				_blastDir.x * _impulseMag,
				_blastDir.y * _impulseMag,
				_blastDir.z * _impulseMag
			)
		);
		physicsWorld.addAngularImpulse(
			_node,
			new GM3D_Vec3(
				random_range(-0.60, 0.60),
				random_range(-0.60, 0.60),
				random_range(-0.60, 0.60)
			)
		);

		array_push(fxBursts, {
			node : _node,
			ttl : random_range(2.1, 2.8),
			hasPhysics : true,
		});
	}
};

spawnCrateStatic = function (_asset, _bounds, _position, _scale, _yawDeg)
{
	if (_asset == undefined || _bounds == undefined)
	{
		return undefined;
	}

	var _scaleVec = new GM3D_Vec3(_scale);
	var _boundsMin = _bounds.min;
	var _boundsMax = _bounds.max;
	var _visualOffset = new GM3D_Vec3(
		-(_boundsMin.x + _boundsMax.x) * 0.5 * _scale,
		-_boundsMin.y * _scale,
		-(_boundsMin.z + _boundsMax.z) * 0.5 * _scale
	);

	return sampleSpawnStaticSceneShape(
		scene,
		_asset,
		_position,
		_scaleVec,
		GM3D_EPhysicsShapeType.ConvexHull,
		_yawDeg,
		_visualOffset
	);
};

spawnTargetSlot = function (_slotIndex)
{
	if (_slotIndex < 0 || _slotIndex >= array_length(targetSlots))
	{
		return;
	}

	var _slot = targetSlots[_slotIndex];
	if (_slot.isActive)
	{
		return;
	}

	var _asset = assetTargetLarge;
	var _bounds = boundsTargetLarge;
	if (_asset == undefined)
	{
		_slot.respawnTimer = 2.0;
		targetSlots[_slotIndex] = _slot;
		return;
	}

	var _spawnPos = new GM3D_Vec3(_slot.basePos.x, _slot.basePos.y, _slot.basePos.z);
	var _node = scene.createNode("fpsTarget_" + string(_slotIndex));
	_node.setLocalPosition(_spawnPos);
	var _spawnRot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), targetFacingYaw);
	_node.setLocalRotation(_spawnRot.normalizeSafe(0.000001));

	var _visualRoot = _asset.spawnInto(scene, _node);
	if (_visualRoot != undefined)
	{
		var _targetScale = 3.10;
		var _targetOffset = new GM3D_Vec3();
		if (_bounds != undefined)
		{
			var _boundsMin = _bounds.min;
			var _boundsMax = _bounds.max;
			_targetOffset = new GM3D_Vec3(
				-(_boundsMin.x + _boundsMax.x) * 0.5 * _targetScale,
				-_boundsMin.y * _targetScale,
				-(_boundsMin.z + _boundsMax.z) * 0.5 * _targetScale
			);
		}

		_visualRoot.setLocalPosition(_targetOffset);
		_visualRoot.setLocalScale(new GM3D_Vec3(_targetScale));
	}

	var _body = new GM3D_PhysicsBodyComponent();
	_body.setMotionType(GM3D_EPhysicsMotionType.Kinematic);
	_body.setLayer(GM3D_EPhysicsLayer.Default);
	_body.setStartAwake(true);

	var _shape = new GM3D_PhysicsShapeComponent();
	_shape.setShapeType(GM3D_EPhysicsShapeType.ConvexHull);
	_shape.setFriction(0.25);
	_shape.setRestitution(0.0);

	_node.addComponent(_body);
	_node.addComponent(_shape);

	_slot.node = _node;
	_slot.visualRoot = _visualRoot;
	_slot.isActive = true;
	_slot.respawnTimer = 0.0;
	targetSlots[_slotIndex] = _slot;
	targetNodeNameToIndex[$ _node.name] = _slotIndex;

	if (physicsWorldReady)
	{
		scene.update(0.0);
		physicsWorld.addNode(_node);
	}
};

destroyTargetSlot = function (_slotIndex, _spawnFx, _impactPoint, _impactDir)
{
	if (_slotIndex < 0 || _slotIndex >= array_length(targetSlots))
	{
		return;
	}

	var _slot = targetSlots[_slotIndex];
	if (!_slot.isActive || _slot.node == undefined)
	{
		return;
	}

	var _targetNode = _slot.node;
	var _targetName = _targetNode.name;
	var _targetPos = _targetNode.getWorldPosition();
	var _wasLarge = true;

	if (variable_struct_exists(targetNodeNameToIndex, _targetName))
	{
		variable_struct_remove(targetNodeNameToIndex, _targetName);
	}

	if (physicsWorld != undefined)
	{
		physicsWorld.removeNode(_targetNode);
	}
	_targetNode.destroy(true);

	_slot.node = undefined;
	_slot.visualRoot = undefined;
	_slot.isActive = false;
	_slot.respawnTimer = random_range(0.9, 2.0);
	targetSlots[_slotIndex] = _slot;

	if (!_spawnFx)
	{
		return;
	}

	var _burstOrigin = _targetPos;
	if (_impactPoint != undefined)
	{
		_burstOrigin = _impactPoint;
	}

	spawnTargetDebrisBurst(_burstOrigin, _impactDir);

	if (assetSmoke != undefined)
	{
		var _smokeScale = _wasLarge ? 0.55 : 0.45;
		var _smoke = sampleSpawnVisual(
			scene,
			assetSmoke,
			_burstOrigin,
			new GM3D_Vec3(_smokeScale),
			random(360.0)
		);
		if (_smoke != undefined)
		{
			array_push(fxBursts, {
				node : _smoke,
				ttl : 0.45,
				hasPhysics : false,
			});
		}
	}
};

spawnAmmoPickupSlot = function (_slotIndex)
{
	if (_slotIndex < 0 || _slotIndex >= array_length(ammoSlots))
	{
		return;
	}

	var _slot = ammoSlots[_slotIndex];
	if (_slot.isActive)
	{
		return;
	}

	var _asset = _slot.useLarge ? assetCrateMedium : assetCrateSmall;
	var _bounds = _slot.useLarge ? boundsCrateMedium : boundsCrateSmall;
	if (_asset == undefined)
	{
		_slot.respawnTimer = random_range(ammoRespawnMin, ammoRespawnMax);
		ammoSlots[_slotIndex] = _slot;
		return;
	}

	var _spawnPos = new GM3D_Vec3(_slot.basePos.x, _slot.basePos.y + 0.42, _slot.basePos.z);
	var _node = scene.createNode("fpsAmmo_" + string(_slotIndex));
	_node.setLocalPosition(_spawnPos);

	var _visualRoot = _asset.spawnInto(scene, _node);
	if (_visualRoot != undefined)
	{
		var _pickupScale = _slot.useLarge ? 0.78 : 0.74;
		var _pickupOffset = new GM3D_Vec3();
		if (_bounds != undefined)
		{
			var _boundsMin = _bounds.min;
			var _boundsMax = _bounds.max;
			_pickupOffset = new GM3D_Vec3(
				-(_boundsMin.x + _boundsMax.x) * 0.5 * _pickupScale,
				-_boundsMin.y * _pickupScale,
				-(_boundsMin.z + _boundsMax.z) * 0.5 * _pickupScale
			);
		}

		_visualRoot.setLocalPosition(_pickupOffset);
		_visualRoot.setLocalScale(new GM3D_Vec3(_pickupScale));
	}

	var _light = new GM3D_LightComponent();
	_light.setType(GM3D_ELightType.Point);
	_light.setColor(make_colour_rgb(110, 215, 255));
	_light.setIntensity(2.4);
	_light.setRange(2.9);
	_node.addComponent(_light);

	var _body = new GM3D_PhysicsBodyComponent();
	_body.setMotionType(GM3D_EPhysicsMotionType.Kinematic);
	_body.setLayer(GM3D_EPhysicsLayer.Trigger);
	_body.setIsSensor(true);
	_body.setStartAwake(true);

	var _shape = new GM3D_PhysicsShapeComponent();
	_shape.setShapeType(GM3D_EPhysicsShapeType.Sphere);
	_shape.setHalfExtents(new GM3D_Vec3(0.62));
	_shape.setFriction(0.0);
	_shape.setRestitution(0.0);

	_node.addComponent(_body);
	_node.addComponent(_shape);

	_body.addContactCallback(ammoContactCallback, GM3D_EPhysicsContactEventMask.Enter);

	_slot.node = _node;
	_slot.isActive = true;
	_slot.respawnTimer = 0.0;
	_slot.spin = random(6.28318530718);
	ammoSlots[_slotIndex] = _slot;
	ammoNodeNameToIndex[$ _node.name] = _slotIndex;

	if (physicsWorldReady)
	{
		scene.update(0.0);
		physicsWorld.addNode(_node);

		var _rot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), _slot.spin);
		physicsWorld.setBodyPositionRotation(
			_node,
			_spawnPos,
			_rot.normalizeSafe(0.000001),
			false
		);
	}
};

collectAmmoPickup = function (_slotIndex, _pickupNode)
{
	if (_slotIndex < 0 || _slotIndex >= array_length(ammoSlots))
	{
		return;
	}

	var _slot = ammoSlots[_slotIndex];
	if (!_slot.isActive)
	{
		return;
	}

	if (_pickupNode != undefined)
	{
		var _pickupName = _pickupNode.name;
		if (variable_struct_exists(ammoNodeNameToIndex, _pickupName))
		{
			variable_struct_remove(ammoNodeNameToIndex, _pickupName);
		}

		if (physicsWorld != undefined)
		{
			physicsWorld.removeNode(_pickupNode);
		}


		_pickupNode.destroy(true);
	}

	_slot.node = undefined;
	_slot.isActive = false;
	_slot.respawnTimer = random_range(ammoRespawnMin, ammoRespawnMax);
	ammoSlots[_slotIndex] = _slot;

	ammoReserve = min(ammoReserve + ammoPickupAmount, ammoReserveCap);
	ammoCollected += 1;
	audio_play_sound(sndClick, 0, false);
};

onAmmoPickupContact = function (_event)
{
	if (_event == undefined || _event.type != GM3D_EPhysicsContactEvent.Enter)
	{
		return;
	}

	if (_event.selfNode == undefined || _event.otherNode == undefined)
	{
		return;
	}

	if (playerNode == undefined || _event.otherNode.name != playerNode.name)
	{
		return;
	}

	var _pickupName = _event.selfNode.name;
	if (!variable_struct_exists(ammoNodeNameToIndex, _pickupName))
	{
		return;
	}

	var _slotIndex = ammoNodeNameToIndex[$ _pickupName];
	if (!is_real(_slotIndex))
	{
		return;
	}
	_slotIndex = floor(_slotIndex);

	collectAmmoPickup(_slotIndex, _event.selfNode);
};

ammoContactCallback = method(self, onAmmoPickupContact);

////////////////////////////////////////////////////////////////////////////
// Arena construction

// Hidden ground collider.
var _arenaHalfExtent = 20.0;
sampleSpawnStaticBox(
	scene,
	undefined,
	new GM3D_Vec3(0.0, -0.5, 0.0),
	new GM3D_Vec3(1.0),
	new GM3D_Vec3(_arenaHalfExtent, 0.5, _arenaHalfExtent),
	0.0
);

// Build a simple range shape with side rails and a clear backstop.
var _sideRailLayout = [
	[-12.5, 7.0, 1.10, 90.0],
	[-12.5, -3.0, 1.10, 90.0],
	[12.5, 7.0, 1.10, 90.0],
	[12.5, -3.0, 1.10, 90.0],
];

for (var _railIdx = 0; _railIdx < array_length(_sideRailLayout); ++_railIdx)
{
	var _rail = _sideRailLayout[_railIdx];
	spawnCrateStatic(
		assetCrateWide,
		boundsCrateWide,
		new GM3D_Vec3(_rail[0], 0.0, _rail[1]),
		_rail[2],
		_rail[3]
	);
}

for (var _x = -10.0; _x <= 10.01; _x += 5.0)
{
	spawnCrateStatic(
		assetCrateWide,
		boundsCrateWide,
		new GM3D_Vec3(_x, 0.0, -18.0),
		1.24,
		0.0
	);
	spawnCrateStatic(
		assetCrateWide,
		boundsCrateWide,
		new GM3D_Vec3(_x, 1.1, -18.0),
		1.18,
		0.0
	);
}

// Minimal local cover near the player so movement is optional.
var _coverLayout = [
	[-5.2, 10.6, 0.96, 0.0, 1],
	[5.2, 10.6, 0.96, 0.0, 1],
	[0.0, 9.0, 0.88, 0.0, 2],
];

for (var _coverIdx = 0; _coverIdx < array_length(_coverLayout); ++_coverIdx)
{
	var _row = _coverLayout[_coverIdx];
	var _assetType = _row[4];
	var _asset = assetCrateWide;
	var _bounds = boundsCrateWide;
	if (_assetType == 1)
	{
		_asset = assetCrateMedium;
		_bounds = boundsCrateMedium;
	}
	else if (_assetType == 2)
	{
		_asset = assetCrateSmall;
		_bounds = boundsCrateSmall;
	}

	spawnCrateStatic(
		_asset,
		_bounds,
		new GM3D_Vec3(_row[0], 0.0, _row[1]),
		_row[2],
		_row[3]
	);
}

////////////////////////////////////////////////////////////////////////////
// Targets and ammo pickups

var _targetAnchors = [
	new GM3D_Vec3(-11.5, 2.1, -14.8),
	new GM3D_Vec3(-8.8, 2.1, -14.8),
	new GM3D_Vec3(-6.1, 2.1, -14.8),
	new GM3D_Vec3(-3.4, 2.1, -14.8),
	new GM3D_Vec3(-0.7, 2.1, -14.8),
	new GM3D_Vec3(2.0, 2.1, -14.8),
	new GM3D_Vec3(4.7, 2.1, -14.8),
	new GM3D_Vec3(7.4, 2.1, -14.8),
	new GM3D_Vec3(10.1, 2.1, -14.8),
];

var _targetMoveModes = [
	1, 2, 0, 1, 0, 2, 1, 0, 2,
];

for (var _targetIdx = 0; _targetIdx < array_length(_targetAnchors); ++_targetIdx)
{
	array_push(targetSlots, {
		basePos : _targetAnchors[_targetIdx],
		moveMode : _targetMoveModes[_targetIdx],
		slideAmp : random_range(1.3, 2.1),
		liftAmp : random_range(0.35, 0.80),
		speed : random_range(0.9, 1.5),
		phase : random_range(0.0, 6.28318530718),
		isActive : false,
		node : undefined,
		visualRoot : undefined,
		respawnTimer : random_range(0.2, 1.0),
	});

	spawnTargetSlot(_targetIdx);
}

var _ammoAnchors = [
	new GM3D_Vec3(-8.5, 0.0, 13.8),
	new GM3D_Vec3(8.5, 0.0, 13.8),
];

for (var _ammoIdx = 0; _ammoIdx < array_length(_ammoAnchors); ++_ammoIdx)
{
	array_push(ammoSlots, {
		basePos : _ammoAnchors[_ammoIdx],
		useLarge : false,
		isActive : false,
		node : undefined,
		spin : random_range(0.0, 6.28318530718),
		respawnTimer : random_range(0.2, 1.5),
	});

	spawnAmmoPickupSlot(_ammoIdx);
}

// Register all static and kinematic bodies created during setup.
scene.update(0.0);
physicsWorld.syncScene();
physicsWorldReady = true;

////////////////////////////////////////////////////////////////////////////
// Player controller and first-person weapon setup

playerNode = scene.createNode("fpsPlayer");
playerNode.setLocalPosition(new GM3D_Vec3(0.0, 1.35, 14.0));

playerController = new GM3D_CharacterControllerComponent();
playerController.setRadius(0.33);
playerController.setHalfHeight(0.92);
playerController.setStepHeight(0.34);
playerController.setMaxSlopeAngle(degtorad(55.0));
playerController.setLayer(GM3D_EPhysicsLayer.Character);
playerController.setMass(80.0);
playerController.setMaxStrength(180.0);
playerController.setPredictiveContactDistance(0.10);

playerNode.addComponent(playerController);
physicsWorld.addCharacter(playerNode);
physicsWorld.setCharacterVelocity(playerNode, new GM3D_Vec3());

weaponNode = scene.createNode("fpsWeaponAnchor");
camNode.addChild(weaponNode);
	weaponNode.setLocalPosition(weaponBasePos);

if (assetBlaster != undefined)
{
	weaponVisualRoot = assetBlaster.spawnInto(scene, weaponNode);
	if (weaponVisualRoot != undefined)
	{
		var _weaponScale = 0.74;
		var _weaponOffset = new GM3D_Vec3();
		if (boundsBlaster != undefined)
		{
			var _boundsMin = boundsBlaster.min;
			var _boundsMax = boundsBlaster.max;
			_weaponOffset = new GM3D_Vec3(
				-(_boundsMin.x + _boundsMax.x) * 0.5 * _weaponScale,
				-(_boundsMin.y + _boundsMax.y) * 0.5 * _weaponScale,
				-(_boundsMin.z + _boundsMax.z) * 0.5 * _weaponScale
			);
		}

		weaponVisualRoot.setLocalPosition(_weaponOffset);
		weaponVisualRoot.setLocalScale(new GM3D_Vec3(_weaponScale));

		var _weaponYaw = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(0.0));
		weaponVisualRoot.setLocalRotation(_weaponYaw.normalizeSafe(0.000001));
	}
}

// Prime camera state before the first rendered frame.
var _startPos = playerNode.getWorldPosition();
camPosition = new GM3D_Vec3(_startPos.x, _startPos.y + camEyeHeight, _startPos.z);
var _initialForward = new GM3D_Vec3(0.0, sin(degtorad(8.0)), cos(degtorad(8.0)));
camNode.setLocalPosition(camPosition);
camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_initialForward));
