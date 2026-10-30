////////////////////////////////////////////////////////////////////////////////
//
// This sample showcases a physics playground with a character controller.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

sampleTitle = "Physics Playground";
sampleDesc = "Character capsule + forest arena + trigger coin pickups";

// Camera and movement tuning used by the third-person controller.
lookSense = 0.18;
camDistance = 3.3;
camHeight = 0.5;
camSmooth = 12.0;
camMinDistance = 0.45;
camCollisionPadding = 0.12;
camObstructionLerpSpeed = 28.0;
camRecoveryLerpSpeed = 8.0;
camCurrentDistance = camDistance;
camOcclusionMask = (
	GM3D_EPhysicsLayer.Static
	| GM3D_EPhysicsLayer.Default
	| GM3D_EPhysicsLayer.Debris
);
walkSpeed = 3;
runSpeed = 5;
airControl = 0.4;
jumpSpeed = 5.2;
doubleJumpSpeed = 4.8;
slopeSlideSpeed = 3.4;
slopeSlideControl = 0.35;
slopeSlideMinDownhillY = 0.05;
maxJumpCount = 2;
jumpCount = 0;

playerGroundState = GM3D_ECharacterGroundState.InAir;
playerVel = new GM3D_Vec3();
playerVerticalVel = 0.0;
coinsCollected = 0;
coinsTotal = 0;
coinTriggerNodes = [];
coinTriggerBodies = [];
coinNodeNameToIndex = {};
coinActive = [];
coinContactCallback = undefined;

// Load all assets up front so spawn helpers can reuse them throughout setup.
assetCharacter = loadScene("kenney_mini-characters/character-female-b.glb");
assetPlatformProp = loadScene("kenney_platformer-kit/platform.glb");
assetTree = loadScene("kenney_platformer-kit/tree.glb");
assetTreePine = loadScene("kenney_platformer-kit/tree-pine.glb");
assetFlowers = loadScene("kenney_platformer-kit/flowers.glb");
assetGrass = loadScene("kenney_platformer-kit/grass.glb");
assetRocks = loadScene("kenney_platformer-kit/rocks.glb");
assetCoinGold = loadScene("kenney_platformer-kit/coin-gold.glb");
assetFox = loadScene("kenney_cube-pets_1.0/animal-fox.glb");

coinBoundingBox = (assetCoinGold != undefined) ? assetCoinGold.getBoundingBox() : undefined;

// Create the sample camera and extend far clip for the full arena.
var _camera = createCamera(scene, "physicsCamera");
camNode = _camera.node;
camComponent = _camera.component;
camComponent.setFar(350.0);

// Add directional sunlight and fog to match the forest atmosphere.
createDirLight(
	scene,
	"physicsSun",
	new GM3D_Vec3(0.35, 0.85, 0.3),
	c_white
);

var _env = createEnvVolume(
	scene,
	"physicsEnv",
	new GM3D_Vec3(50000.0),
	make_colour_rgb(52, 74, 58)
);
_env.component.setFogEnabled(true);
_env.component.setFogColor(make_colour_rgb(68, 98, 72));
_env.component.setFogStart(14.0);
_env.component.setFogEnd(78.0);

// Initialize the dedicated physics world used by this sample.
physicsWorld = new GM3D_PhysicsWorld(scene, {
	maxBodies : 512,
	fixedTimeStep : 1.0 / 60.0,
	maxSubSteps : 4,
});
physicsWorld.setGravity(new GM3D_Vec3(0.0, -9.81, 0.0));
physicsDebugDraw = false;
physicsWorld.setDebugDrawEnabled(physicsDebugDraw);

// Fit character capsule from avatar bounds when available.
playerCapsuleRadius = 0.32;
playerCapsuleHalfHeight = 0.9;
playerCapsuleStepHeight = 0.35;
playerAvatarYOffset = 0.0;

if (assetCharacter != undefined)
{
	var _characterBoundingBox = assetCharacter.getBoundingBox();
	var _characterBoundsMin = _characterBoundingBox.min;
	var _characterBoundsMax = _characterBoundingBox.max;
	var _characterHeight = max(_characterBoundsMax.y - _characterBoundsMin.y, 0.25);
	var _characterRadiusFit = min(
		_characterBoundsMax.x - _characterBoundsMin.x,
		_characterBoundsMax.z - _characterBoundsMin.z
	) * 0.5;

	playerCapsuleRadius = clamp(_characterRadiusFit, 0.12, 0.65);
	playerCapsuleHalfHeight = max(_characterHeight * 0.5 - playerCapsuleRadius, 0.05);

	var _capsuleTotalHeight = (playerCapsuleHalfHeight + playerCapsuleRadius) * 2.0;
	playerCapsuleStepHeight = clamp(_capsuleTotalHeight * 0.18, 0.2, 0.45);

	var _capsuleBottom = -(playerCapsuleHalfHeight + playerCapsuleRadius);
	playerAvatarYOffset = _capsuleBottom - _characterBoundsMin.y;
}

// Remove a collected coin trigger and all nodes it owns from scene + physics.
_collectCoinPickup = function (_coinIdx, _triggerNode)
{
	if (_coinIdx < 0 || _coinIdx >= coinsTotal || !coinActive[_coinIdx])
	{
		return;
	}

	coinActive[_coinIdx] = false;
	coinsCollected = min(coinsCollected + 1, coinsTotal);

	var _triggerName = _triggerNode.name;
	if (variable_struct_exists(coinNodeNameToIndex, _triggerName))
	{
		variable_struct_remove(coinNodeNameToIndex, _triggerName);
	}

	coinTriggerNodes[_coinIdx] = undefined;
	coinTriggerBodies[_coinIdx] = undefined;

	_triggerNode.destroy(true);
};

// Trigger callback fired when the player enters a coin trigger volume.
_onCoinTriggerContact = function (_event)
{
	if (_event == undefined || _event.type != GM3D_EPhysicsContactEvent.Enter)
	{
		return;
	}

	if (_event.otherNode == undefined || _event.selfNode == undefined)
	{
		return;
	}

	if (_event.otherNode.name != playerNode.name)
	{
		return;
	}

	var _triggerName = _event.selfNode.name;
	if (!variable_struct_exists(coinNodeNameToIndex, _triggerName))
	{
		return;
	}

	var _coinIdx = coinNodeNameToIndex[$ _triggerName];
	if (!is_real(_coinIdx))
	{
		return;
	}
	_coinIdx = floor(_coinIdx);

	_collectCoinPickup(_coinIdx, _event.selfNode);
};

var _arenaHalfExtent = 18.0;
var _groundHalfHeight = 0.5;
var _platformBoundingBox = (assetPlatformProp != undefined) ? assetPlatformProp.getBoundingBox() : undefined;
var _treeBoundingBox = (assetTree != undefined) ? assetTree.getBoundingBox() : undefined;
var _treePineBoundingBox = (assetTreePine != undefined) ? assetTreePine.getBoundingBox() : undefined;
var _rockBoundingBox = (assetRocks != undefined) ? assetRocks.getBoundingBox() : undefined;

// Build an invisible gameplay ground collider (no ground mesh).
sampleSpawnStaticBox(
	scene,
	undefined,
	new GM3D_Vec3(0.0, -_groundHalfHeight, 0.0),
	new GM3D_Vec3(1.0),
	new GM3D_Vec3(_arenaHalfExtent, _groundHalfHeight, _arenaHalfExtent),
	0.0
);

random_set_seed(24680);

// Place raised platforms to create jumps, drops, and routing options.
var _platformLayout = [
	[-6.0, -3.0, 0.15, 10.0],
	[5.0, -4.5, 0.2, -15.0],
	[-4.2, 4.8, 0.12, -5.0],
	[6.5, 3.7, 0.18, 22.0],
];

for (var _pi = 0; _pi < array_length(_platformLayout); ++_pi)
{
	if (_platformBoundingBox == undefined)
	{
		continue;
	}

	var _p = _platformLayout[_pi];
	var _px = _p[0];
	var _pz = _p[1];
	var _py = _p[2];
	var _pyaw = _p[3];
	var _platformScale = new GM3D_Vec3(2.4, 0.8, 2.4);
	var _platformBoundsMin = _platformBoundingBox.min;
	var _platformBoundsMax = _platformBoundingBox.max;
	var _platformCenterLocal = new GM3D_Vec3(
		(_platformBoundsMin.x + _platformBoundsMax.x) * 0.5 * _platformScale.x,
		(_platformBoundsMin.y + _platformBoundsMax.y) * 0.5 * _platformScale.y,
		(_platformBoundsMin.z + _platformBoundsMax.z) * 0.5 * _platformScale.z
	);
	var _platformHalfExtents = new GM3D_Vec3(
		max((_platformBoundsMax.x - _platformBoundsMin.x) * _platformScale.x * 0.5 * 0.92, 0.15),
		max((_platformBoundsMax.y - _platformBoundsMin.y) * _platformScale.y * 0.5 * 0.85, 0.08),
		max((_platformBoundsMax.z - _platformBoundsMin.z) * _platformScale.z * 0.5 * 0.92, 0.15)
	);
	var _platformCenterWorldOffset = _platformCenterLocal.clone();
	var _platformRot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_pyaw));
	_platformCenterWorldOffset.applyQuaternion(_platformRot.normalizeSafe(0.000001));
	var _platformColliderPos = new GM3D_Vec3(
		_px + _platformCenterWorldOffset.x,
		_py + _platformCenterWorldOffset.y,
		_pz + _platformCenterWorldOffset.z
	);
	var _platformVisualOffset = _platformCenterLocal.clone();
	_platformVisualOffset.negate();

	sampleSpawnStaticBox(
		scene,
		assetPlatformProp,
		_platformColliderPos,
		_platformScale,
		_platformHalfExtents,
		_pyaw,
		_platformVisualOffset
	);
}

// Scatter a forest ring around the central play zone, including colliders.
var _treeCount = 84;
for (var _i = 0; _i < _treeCount; ++_i)
{
	var _treeSrc = ((_i mod 4) == 0) ? assetTreePine : assetTree;
	if (_treeSrc == undefined)
	{
		continue;
	}

	var _radius = random_range(4.2, _arenaHalfExtent - 1.2);
	var _angle = random(360.0);
	var _tx = lengthdir_x(_radius, _angle);
	var _tz = lengthdir_y(_radius, _angle);
	var _scale = random_range(0.75, 1.35);
	var _yaw = random(360.0);
	var _isPine = (_treeSrc == assetTreePine);
	var _selectedTreeBoundingBox = _isPine ? _treePineBoundingBox : _treeBoundingBox;
	if (_selectedTreeBoundingBox == undefined)
	{
		continue;
	}

	var _treeScale = new GM3D_Vec3(_scale);
	var _treeBoundsMin = _selectedTreeBoundingBox.min;
	var _treeBoundsMax = _selectedTreeBoundingBox.max;
	var _treeVisualOffset = new GM3D_Vec3(
		-(_treeBoundsMin.x + _treeBoundsMax.x) * 0.5 * _treeScale.x,
		-_treeBoundsMin.y * _treeScale.y,
		-(_treeBoundsMin.z + _treeBoundsMax.z) * 0.5 * _treeScale.z
	);
	sampleSpawnStaticSceneShape(
		scene,
		_treeSrc,
		new GM3D_Vec3(_tx, 0.0, _tz),
		_treeScale,
		GM3D_EPhysicsShapeType.ConvexHull,
		_yaw,
		_treeVisualOffset
	);
}

// Fill gaps with undergrowth visuals for richer scene composition.
var _floraCount = 90;
for (var _fi = 0; _fi < _floraCount; ++_fi)
{
	var _floraSrc = ((_fi mod 2) == 0) ? assetGrass : assetFlowers;
	if (_floraSrc == undefined)
	{
		continue;
	}

	var _fx = random_range(-_arenaHalfExtent + 1.0, _arenaHalfExtent - 1.0);
	var _fz = random_range(-_arenaHalfExtent + 1.0, _arenaHalfExtent - 1.0);
	var _fdistSq = _fx * _fx + _fz * _fz;
	if (_fdistSq < 6.0 * 6.0)
	{
		continue;
	}

	var _fscale = random_range(0.8, 1.35);
	sampleSpawnVisual(
		scene,
		_floraSrc,
		new GM3D_Vec3(_fx, 0.0, _fz),
		new GM3D_Vec3(_fscale),
		random(360.0)
	);
}

// Add rock clusters with colliders to create movement chokepoints.
var _rockLayout = [
	[-8.0, -1.5, 1.2, 15.0],
	[-3.5, -7.0, 1.0, 32.0],
	[2.8, -5.8, 1.15, -20.0],
	[7.2, -1.0, 1.25, 44.0],
	[6.0, 5.0, 1.1, -35.0],
	[0.5, 7.6, 1.05, 18.0],
	[-6.7, 6.2, 1.2, -28.0],
	[-1.8, 3.8, 1.0, 9.0],
];

for (var _ri = 0; _ri < array_length(_rockLayout); ++_ri)
{
	if (_rockBoundingBox == undefined)
	{
		continue;
	}

	var _r = _rockLayout[_ri];
	var _rx = _r[0];
	var _rz = _r[1];
	var _rs = _r[2];
	var _ryaw = _r[3];
	var _rockScale = new GM3D_Vec3(_rs);
	var _rockBoundsMin = _rockBoundingBox.min;
	var _rockBoundsMax = _rockBoundingBox.max;
	var _rockVisualOffset = new GM3D_Vec3(
		-(_rockBoundsMin.x + _rockBoundsMax.x) * 0.5 * _rockScale.x,
		-_rockBoundsMin.y * _rockScale.y,
		-(_rockBoundsMin.z + _rockBoundsMax.z) * 0.5 * _rockScale.z
	);
	sampleSpawnStaticSceneShape(
		scene,
		assetRocks,
		new GM3D_Vec3(_rx, 0.0, _rz),
		_rockScale,
		GM3D_EPhysicsShapeType.Mesh,
		_ryaw,
		_rockVisualOffset
	);
}

// Spawn ambient animated foxes to keep the arena visually alive.
var _foxIdleAnim = 0;
if (assetFox != undefined && assetFox.animationCount > 0)
{
	_foxIdleAnim = findAnimIndex(assetFox, "idle");
}

var _foxLayout = [
	[-2.5, -3.8, 18.0],
	[3.4, -2.9, -22.0],
	[4.6, 2.7, 90.0],
	[-4.8, 3.0, -110.0],
];

for (var _foxIdx = 0; _foxIdx < array_length(_foxLayout); ++_foxIdx)
{
	var _f = _foxLayout[_foxIdx];
	var _fx = _f[0];
	var _fz = _f[1];
	var _fyaw = _f[2];
	var _foxRoot = sampleSpawnVisual(
		scene,
		assetFox,
		new GM3D_Vec3(_fx, 0.0, _fz),
		new GM3D_Vec3(0.3),
		_fyaw
	);
	if (_foxRoot == undefined)
	{
		continue;
	}

	if (assetFox.animationCount > 0)
	{
		var _foxAnimComp = _foxRoot.findAnimationComponent();
		if (_foxAnimComp != undefined)
		{
			_foxAnimComp.setEnabled(true);
			_foxAnimComp.setTime(random(10.0));
			_foxAnimComp.setSpeed(random_range(0.85, 1.15));
			_foxAnimComp.play(_foxIdleAnim, true);
		}
	}
}

// Place collectible coin triggers in elevated and route-driving positions.
var _coinLayout = [
	[-7.0, 3.15, -2.8],
	[-4.6, 4.3, -0.8],
	[-1.3, 3.05, -5.4],
	[2.4, 4.45, -2.6],
	[5.4, 3.2, -4.3],
	[7.2, 4.35, -0.6],
	[5.8, 3.15, 3.5],
	[2.5, 4.4, 6.3],
	[-1.8, 3.2, 6.8],
	[-6.2, 4.3, 3.1],
];

coinsTotal = array_length(_coinLayout);
coinsCollected = 0;
coinTriggerNodes = array_create(coinsTotal, undefined);
coinTriggerBodies = array_create(coinsTotal, undefined);
coinActive = array_create(coinsTotal, false);

for (var _coinIdx = 0; _coinIdx < coinsTotal; ++_coinIdx)
{
	var _coin = _coinLayout[_coinIdx];
	var _coinPickup = sampleSpawnCoinPickup(
		scene,
		assetCoinGold,
		coinBoundingBox,
		_coinIdx,
		new GM3D_Vec3(_coin[0], _coin[1], _coin[2]),
		0.9,
		0.21
	);

	if (_coinPickup != undefined)
	{
		var _coinNode = _coinPickup.node;
		coinTriggerNodes[_coinIdx] = _coinNode;
		coinTriggerBodies[_coinIdx] = _coinPickup.body;
		coinNodeNameToIndex[$ _coinNode.name] = _coinIdx;
		coinActive[_coinIdx] = true;
	}
}

// A dynamic elevator platform constrained to the static world on Y.
platformNode = scene.createNode("MovingPlatform");
platformNode.setLocalPosition(new GM3D_Vec3(0.0, 1.5, -2.0));

var _platformBody = new GM3D_PhysicsBodyComponent();
_platformBody.setMotionType(GM3D_EPhysicsMotionType.Dynamic);
_platformBody.setLayer(GM3D_EPhysicsLayer.Default);
_platformBody.setMass(80.0);
_platformBody.setAllowSleeping(false);

var _platformShape = new GM3D_PhysicsShapeComponent();
_platformShape.setShapeType(GM3D_EPhysicsShapeType.Box);
_platformShape.setHalfExtents(new GM3D_Vec3(1.5, 0.25, 1.5));
_platformShape.setFriction(0.95);
platformNode.addComponent(_platformBody);
platformNode.addComponent(_platformShape);

platformConstraint = new GM3D_PhysicsConstraintComponent();
platformConstraint.setType(GM3D_EPhysicsConstraintType.Slider);
platformNode.addComponent(platformConstraint);

if (assetPlatformProp != undefined)
{
	var _platformVisual = assetPlatformProp.spawnInto(scene, platformNode);
	if (_platformVisual != undefined)
	{
		_platformVisual.setLocalScale(new GM3D_Vec3(2.2, 0.75, 2.2));
	}
}

// Resolve the world-space pivot before registering the body and constraint.
scene.update(0.0);
physicsWorld.syncScene();
platformConstraint.setPivot(platformNode.getWorldPosition());
platformConstraint.setSliderAxis(new GM3D_Vec3(0.0, 1.0, 0.0));
platformConstraint.setLimitsEnabled(true);
platformConstraint.setLimitMin(-5.0);
platformConstraint.setLimitMax(0.0);
physicsWorld.addConstraint(platformConstraint);
physicsWorld.setConstraintMotorMode(platformConstraint, GM3D_EConstraintMotorMode.Position);
physicsWorld.setConstraintMotorMaxForce(platformConstraint, 3500.0);
physicsWorld.setConstraintMotorSpring(platformConstraint, 4.0, 0.9);
physicsWorld.setConstraintMotorTargetPosition(platformConstraint, 0.0);
platformTarget = 0.0;
platformPhase = 0.0;
wasOnElevator = false;

// Create and configure the capsule character controller.
playerNode = scene.createNode("physicsPlayer");
playerNode.setLocalPosition(new GM3D_Vec3(0.0, 1.25, 0.0));

playerController = new GM3D_CharacterControllerComponent();
playerController.setRadius(playerCapsuleRadius);
playerController.setHalfHeight(playerCapsuleHalfHeight);
playerController.setStepHeight(playerCapsuleStepHeight);
playerController.setMaxSlopeAngle(degtorad(55.0));
playerController.setLayer(GM3D_EPhysicsLayer.Character);
playerController.setMass(80.0);
playerController.setMaxStrength(10000.0);
playerController.setPredictiveContactDistance(0.35);

playerNode.addComponent(playerController);
physicsWorld.addCharacter(playerNode);
physicsWorld.setCharacterStickToGroundEnabled(playerNode, true);
physicsWorld.setCharacterVelocity(playerNode, new GM3D_Vec3());

coinContactCallback = method(self, _onCoinTriggerContact);
for (var _coinIdx = 0; _coinIdx < coinsTotal; ++_coinIdx)
{
	if (!coinActive[_coinIdx])
	{
		continue;
	}

	var _coinBody = coinTriggerBodies[_coinIdx];
	if (_coinBody != undefined)
	{
		_coinBody.addContactCallback(coinContactCallback, GM3D_EPhysicsContactEventMask.Enter);
	}
}

// Attach the visual avatar to the controller and configure animation states.
avatarRoot = undefined;
avatarAnimComp = undefined;
avatarIdleAnim = 0;
avatarRunAnim = 0;
avatarSprintAnim = -1;
avatarJumpAnim = -1;
avatarFallAnim = -1;
avatarAnimCurrent = -1;
avatarWasAscending = false;

if (assetCharacter != undefined)
{
	avatarRoot = assetCharacter.spawnInto(scene, playerNode);
	if (avatarRoot != undefined)
	{
		avatarRoot.setLocalPosition(new GM3D_Vec3(0.0, playerAvatarYOffset, 0.0));
		avatarRoot.setLocalScale(new GM3D_Vec3(1.0));

		avatarAnimComp = avatarRoot.findAnimationComponent();
		if (avatarAnimComp != undefined && assetCharacter.animationCount > 0)
		{
			avatarIdleAnim = findAnimIndex(assetCharacter, "idle");
			avatarRunAnim = findAnimIndex(assetCharacter, "walk");
			if (avatarRunAnim == avatarIdleAnim)
			{
				avatarRunAnim = findAnimIndex(assetCharacter, "run");
			}
			avatarSprintAnim = findAnimIndex(assetCharacter, "sprint");

			for (var _animIdx = 0; _animIdx < assetCharacter.animationCount; ++_animIdx)
			{
				var _anim = assetCharacter.getAnimation(_animIdx);
				if (_anim != undefined)
				{
					var _animNameLower = string_lower(string(_anim.path));
					if (avatarJumpAnim < 0 && string_pos("jump", _animNameLower) > 0)
					{
						avatarJumpAnim = _animIdx;
					}

					if (avatarFallAnim < 0 && string_pos("fall", _animNameLower) > 0)
					{
						avatarFallAnim = _animIdx;
					}

					if (avatarJumpAnim >= 0 && avatarFallAnim >= 0)
					{
						break;
					}
				}
			}

			avatarAnimComp.setEnabled(true);
			avatarAnimComp.setTime(0.0);
			avatarAnimComp.setSpeed(1.0);
			avatarAnimComp.play(avatarIdleAnim, true);
			avatarAnimCurrent = avatarIdleAnim;
		}
	}
}

// Prime camera state so the first frame starts from a valid follow position.
var _startPos = playerNode.getWorldPosition();
var _startForward = new GM3D_Vec3(0.0, sin(degtorad(14.0)), cos(degtorad(14.0)));
camPosition = new GM3D_Vec3(
	_startPos.x + _startForward.x * camCurrentDistance,
	_startPos.y + camHeight + _startForward.y * camCurrentDistance,
	_startPos.z + _startForward.z * camCurrentDistance
);
camNode.setLocalPosition(camPosition);
camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_startForward));
