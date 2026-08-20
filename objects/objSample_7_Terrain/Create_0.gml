////////////////////////////////////////////////////////////////////////////////
//
// Terrain showcase sample demonstrating terrain rendering, character movement,
// and vehicle interaction with enter/exit mechanics.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

sampleTitle = "Terrain Showcase";
sampleDesc = "Terrain rendering, character controller, vehicle enter/exit";

// Camera tuning for a third-person follow camera.
lookSense = 0.18;
camHeight = 0.8;
camSmooth = 12.0;

// Character camera limits (on foot).
camDistanceMinCharacter = 1.0;
camDistanceMaxCharacter = 8.0;

// Placeholder vehicle camera limits, replaced below once the vehicle's
// bounding box is known.
camDistanceMinVehicle = 2.0;
camDistanceMaxVehicle = 15.0;

// Apply initial character camera limits
camDistanceMin = camDistanceMinCharacter;
camDistanceMax = camDistanceMaxCharacter;
camDistanceTarget = 4.0;
camCurrentDistance = camDistanceTarget;
camZoomStep = 1.0;
camZoomSmooth = 8.0;
camCollisionPadding = 0.12;
camObstructionLerpSpeed = 28.0;
camRecoveryLerpSpeed = 8.0;
camOcclusionMask = (
	GM3D_EPhysicsLayer.Static
	| GM3D_EPhysicsLayer.Default
	| GM3D_EPhysicsLayer.Debris
);

// Auto-follow camera turn behind the character/vehicle heading while
// mouselook isn't held. A walking character's movement direction can flip
// instantly (e.g. reversing strafe), unlike a vehicle's momentum-smoothed
// heading, so a lower turn speed keeps the camera easing toward the new
// heading instead of snapping.
camPitchFollow = 14.0;
camFollowTurnSpeed = 2.0;

// Character movement tuning.
walkSpeed = 3.5;
runSpeed = 5.5;
airControl = 0.4;
jumpSpeed = 5.2;
doubleJumpSpeed = 4.8;
maxJumpCount = 2;
jumpCount = 0;

playerGroundState = GM3D_ECharacterGroundState.InAir;
playerVel = new GM3D_Vec3();
playerVerticalVel = 0.0;

// Vehicle interaction state.
inVehicle = false;
vehicleEnterExitPromptVisible = false;
vehicleInRangeOfCharacter = false;
vehicleInteractionDistance = 2.5;
characterSavedPosition = new GM3D_Vec3();

// Vehicle input state.
carThrottle = 0.0;
carBrake = 0.0;
carSteering = 0.0;
carHandBrake = 0.0;

// Load all assets up front.
assetCharacter = loadScene("kenney_mini-characters/character-female-b.glb");
assetVehicle = loadScene("kenney_car-kit/suv.glb");
assetTree = loadScene("kenney_platformer-kit/tree.glb");
assetTreePine = loadScene("kenney_platformer-kit/tree-pine.glb");

// Trees are scattered many times over, so use the instanced shader variants
// (also re-assigns the instanced shadow-pass shader).
if (assetTree != undefined)
{
	assignShaders(assetTree, true);
}
if (assetTreePine != undefined)
{
	assignShaders(assetTreePine, true);
}

// Create the sample camera.
var _camera = createCamera(scene, "terrainCamera");
camNode = _camera.node;
camComponent = _camera.component;
camComponent.setFar(500.0);

// Add directional sunlight and fog.
createDirLight(scene, "terrainSun", new GM3D_Vec3(0.35, 0.8, 0.4), c_white);

var _env = createEnvVolume(
	scene,
	"terrainEnv",
	new GM3D_Vec3(50000.0),
	make_colour_rgb(70, 78, 92)
);
_env.component.setFogEnabled(true);
_env.component.setFogColor(make_colour_rgb(92, 104, 122));
_env.component.setFogStart(25.0);
_env.component.setFogEnd(150.0);

// Initialize physics world.
physicsWorld = new GM3D_PhysicsWorld(scene, {
	maxBodies : 512,
	fixedTimeStep : 1.0 / 60.0,
	maxSubSteps : 4,
});
physicsWorld.setGravity(new GM3D_Vec3(0.0, -9.81, 0.0));
physicsDebugDraw = false;
physicsWorld.setDebugDrawEnabled(false);

// Build the terrain from a heightmap image, with a checkerboard texture per
// layer and a colormap tinting the whole surface.
var _terrainSampleSpacing = 10.0;
var _terrainHeightScale = 30.0;

terrainResource = new GM3D_Terrain(
	sprHeightmap, 0,
	new GM3D_Vec3(_terrainSampleSpacing, _terrainHeightScale, _terrainSampleSpacing)
);

// Center the terrain on the origin.
var _terrainWidth = (terrainResource.widthSamples - 1) * _terrainSampleSpacing;
var _terrainDepth = (terrainResource.depthSamples - 1) * _terrainSampleSpacing;
var _terrainHalfWidth = _terrainWidth * 0.5;
var _terrainHalfDepth = _terrainDepth * 0.5;

terrainNode = scene.createNode("Terrain");
terrainNode.setLocalPosition(new GM3D_Vec3(-_terrainHalfWidth, 0.0, -_terrainHalfDepth));

// Blend the terrain's layers together using a splatmap, then tint the result.
terrainResource.setSplatmap(sprite_get_texture(sprSplatmap, 0));
terrainResource.setColormap(sprite_get_texture(sprColormap, 0));

// Give each of the first four layers its own checkerboard color, and turn
// the fifth layer off entirely.
terrainResource.layers[0].setBaseColorTexture(sprite_get_texture(sprCheckerboard, 1));
terrainResource.layers[1].setBaseColorTexture(sprite_get_texture(sprCheckerboard, 2));
terrainResource.layers[2].setBaseColorTexture(sprite_get_texture(sprCheckerboard, 3));
terrainResource.layers[3].setBaseColorTexture(sprite_get_texture(sprCheckerboard, 4));
terrainResource.layers[4].setEnabled(false);

// Tile each layer's texture so it repeats once every few meters.
var _terrainLayerRepeatMeters = 5.0;
var _terrainLayerRepeat = new GM3D_Vec2(1.0 / _terrainLayerRepeatMeters, 1.0 / _terrainLayerRepeatMeters);
for (var _i = 0; _i < 5; ++_i)
{
	terrainResource.layers[_i].setTextureRepeat(_terrainLayerRepeat);
}

// Shift layer 1's texture by a meter, for visual variety.
terrainResource.layers[1].setTextureOffset(new GM3D_Vec2(1.0, 1.0));

// A custom shader can be swapped in to fully restyle the terrain.
//terrainResource.setShader(GM3D_ERenderPass.Forward, shTerrain);
//terrainResource.setShader(GM3D_ERenderPass.Shadow, shTerrainShadow);

terrainComponent = new GM3D_TerrainComponent(terrainResource);
terrainNode.addComponent(terrainComponent);

// Give the terrain solid collision, so the character and vehicle rest on and
// move across its actual surface.
terrainBody = new GM3D_PhysicsBodyComponent();
terrainBody.setMotionType(GM3D_EPhysicsMotionType.Static);
terrainBody.setLayer(GM3D_EPhysicsLayer.Static);
terrainShape = new GM3D_PhysicsShapeComponent();
terrainShape.setShapeType(GM3D_EPhysicsShapeType.HeightField);
terrainShape.setTerrainHeightSource(terrainResource);
terrainShape.setFriction(1.0);
terrainNode.addComponent(terrainBody);
terrainNode.addComponent(terrainShape);

// Fit character capsule from avatar bounds when available, rather than fixed
// guessed proportions that don't match this character asset.
var _playerCapsuleRadius = 0.32;
var _playerCapsuleHalfHeight = 0.9;
var _playerCapsuleStepHeight = 0.35;
var _playerAvatarYOffset = 0.0;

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

	_playerCapsuleRadius = clamp(_characterRadiusFit, 0.12, 0.65);
	_playerCapsuleHalfHeight = max(_characterHeight * 0.5 - _playerCapsuleRadius, 0.05);

	var _capsuleTotalHeight = (_playerCapsuleHalfHeight + _playerCapsuleRadius) * 2.0;
	_playerCapsuleStepHeight = clamp(_capsuleTotalHeight * 0.18, 0.2, 0.45);

	var _capsuleBottom = -(_playerCapsuleHalfHeight + _playerCapsuleRadius);
	_playerAvatarYOffset = _capsuleBottom - _characterBoundsMin.y;
}

// Create character node and spawn visual model high above the terrain
// so it falls down onto the surface.
var _characterSpawnX = 0.0;
var _characterSpawnZ = 10.0;
characterNode = scene.createNode("Character");
characterNode.setLocalPosition(new GM3D_Vec3(
	_characterSpawnX,
	terrainComponent.getHeightAtWorld(_characterSpawnX, _characterSpawnZ) + 10.0,
	_characterSpawnZ
));

characterVisualRoot = undefined;
avatarAnimComp = undefined;
avatarIdleAnim = 0;
avatarWalkAnim = 0;
avatarRunAnim = 0;
avatarJumpAnim = -1;
avatarAnimCurrent = -1;

if (assetCharacter != undefined)
{
	characterVisualRoot = assetCharacter.spawnInto(scene, characterNode);
	if (characterVisualRoot != undefined)
	{
		characterVisualRoot.setLocalPosition(new GM3D_Vec3(0.0, _playerAvatarYOffset, 0.0));

		avatarAnimComp = characterVisualRoot.findAnimationComponent();
		if (avatarAnimComp != undefined && assetCharacter.animationCount > 0)
		{
			avatarIdleAnim = findAnimIndex(assetCharacter, "idle");
			avatarWalkAnim = findAnimIndex(assetCharacter, "walk");
			if (avatarWalkAnim == avatarIdleAnim)
			{
				avatarWalkAnim = findAnimIndex(assetCharacter, "run");
			}
			avatarRunAnim = findAnimIndex(assetCharacter, "sprint");

			for (var _animIdx = 0; _animIdx < assetCharacter.animationCount; ++_animIdx)
			{
				var _anim = assetCharacter.getAnimation(_animIdx);
				if (_anim != undefined)
				{
					var _animNameLower = string_lower(string(_anim.path));
					if (string_pos("jump", _animNameLower) > 0)
					{
						avatarJumpAnim = _animIdx;
						break;
					}
				}
			}
		}
	}
}

// Set up character controller component.
playerController = new GM3D_CharacterControllerComponent();
playerController.setRadius(_playerCapsuleRadius);
playerController.setHalfHeight(_playerCapsuleHalfHeight);
playerController.setStepHeight(_playerCapsuleStepHeight);
playerController.setMaxSlopeAngle(degtorad(45.0));
playerController.setLayer(GM3D_EPhysicsLayer.Character);
playerController.setMass(80.0);
playerController.setMaxStrength(160.0);
playerController.setPredictiveContactDistance(0.12);

characterNode.addComponent(playerController);
physicsWorld.addCharacter(characterNode);
physicsWorld.setCharacterVelocity(characterNode, new GM3D_Vec3());

// Prime camera state so the first frame starts from a valid follow position,
// looking down at the character from behind.
var _startPos = characterNode.getWorldPosition();
var _startForward = new GM3D_Vec3(0.0, sin(degtorad(14.0)), cos(degtorad(14.0)));
camPosition = new GM3D_Vec3(
	_startPos.x + _startForward.x * camCurrentDistance,
	_startPos.y + camHeight + _startForward.y * camCurrentDistance,
	_startPos.z + _startForward.z * camCurrentDistance
);
camNode.setLocalPosition(camPosition);
camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_startForward));

// Spawn vehicle high above the terrain so it falls down onto the surface.
var _vehicleSpawnX = 3.0;
var _vehicleSpawnZ = 16.0;
vehicleRigNode = scene.createNode("Vehicle");
vehicleRigNode.setLocalPosition(new GM3D_Vec3(
	_vehicleSpawnX,
	terrainComponent.getHeightAtWorld(_vehicleSpawnX, _vehicleSpawnZ) + 10.0,
	_vehicleSpawnZ
));

vehicleVisualRoot = undefined;
if (assetVehicle != undefined)
{
	vehicleVisualRoot = assetVehicle.spawnInto(scene, vehicleRigNode);
}

// Resolve vehicle body node.
var _nodeSearchRoot = vehicleVisualRoot ?? vehicleRigNode;
vehicleNode = _nodeSearchRoot;
var _bodyNode = _nodeSearchRoot.findNodeByName("body");
if (_bodyNode != undefined)
{
	vehicleNode = _bodyNode;
}

// Scale zoom limits to the vehicle's largest bounding-box dimension, for
// dynamic, model-agnostic zoom.
var _vehicleBoundingBox = (assetVehicle != undefined) ? assetVehicle.getBoundingBox() : undefined;
if (_vehicleBoundingBox != undefined)
{
	var _vehicleMin = _vehicleBoundingBox.min;
	var _vehicleMax = _vehicleBoundingBox.max;

	var _sizeX = _vehicleMax.x - _vehicleMin.x;
	var _sizeY = _vehicleMax.y - _vehicleMin.y;
	var _sizeZ = _vehicleMax.z - _vehicleMin.z;

	var _maxDimension = _sizeX;
	if (_sizeY > _maxDimension) _maxDimension = _sizeY;
	if (_sizeZ > _maxDimension) _maxDimension = _sizeZ;

	camDistanceMinVehicle = _maxDimension * 1.5;
	camDistanceMaxVehicle = _maxDimension * 3.0;
}

// Vehicle physics body, tuned as a heavy, rugged, terrain-capable SUV.
vehicleBody = new GM3D_PhysicsBodyComponent();
vehicleBody.setMotionType(GM3D_EPhysicsMotionType.Dynamic);
vehicleBody.setLayer(GM3D_EPhysicsLayer.Default);
vehicleBody.setMass(2200.0);
vehicleBody.setLinearDamping(0.1);
vehicleBody.setAngularDamping(0.9);
vehicleNode.addComponent(vehicleBody);

// Vehicle collision shape, tuned for good off-road grip.
vehicleShape = new GM3D_PhysicsShapeComponent();
vehicleShape.setShapeType(GM3D_EPhysicsShapeType.ConvexHull);
vehicleShape.setFriction(0.8);
vehicleNode.addComponent(vehicleShape);

// Resolve and setup wheel nodes.
wheelNodes = [];
wheelComps = [];

var _wheelNodeNames = [
	"wheel-front-left",
	"wheel-front-right",
	"wheel-back-left",
	"wheel-back-right",
];

// Wide track, long wheelbase positions suited to the SUV model.
var _wheelPositions = [
	new GM3D_Vec3(-1.10, -0.45, 1.50),
	new GM3D_Vec3(1.10, -0.45, 1.50),
	new GM3D_Vec3(-1.10, -0.45, -1.60),
	new GM3D_Vec3(1.10, -0.45, -1.60),
];

// Create and configure wheel physics components in FL/FR/RL/RR order.
for (var _i = 0; _i < array_length(_wheelNodeNames); _i++)
{
	var _wheelNode = _nodeSearchRoot.findNodeByName(_wheelNodeNames[_i]);
	if (_wheelNode == undefined)
	{
		_wheelNode = scene.createNode("wheel-" + string(_i));
		vehicleNode.addChild(_wheelNode);
		_wheelNode.setLocalPosition(_wheelPositions[_i]);
	}

	wheelNodes[_i] = _wheelNode;

	// Derive real wheel radius/width from the wheel's own mesh bounds,
	// instead of a fixed guessed size.
	var _wheelDims = sampleGetWheelDimensionsFromMesh(_wheelNode);

	var _wheelComp = new GM3D_PhysicsVehicleWheelComponent();
	_wheelComp.setRadius(_wheelDims.radius);
	_wheelComp.setWidth(_wheelDims.width);
	_wheelComp.setSuspensionMinLength(0.25);
	_wheelComp.setSuspensionMaxLength(0.65);
	_wheelComp.setSuspensionFrequency(2.5);
	// Very high damping is critical to prevent wheel oscillation and clipping.
	_wheelComp.setSuspensionDamping(1.8);
	_wheelComp.setMaxBrakeTorque(6000.0);
	_wheelComp.setMaxHandBrakeTorque(8000.0);
	if (_i <= 1)
	{
		_wheelComp.setMaxSteerAngle(0.50);
	}
	else
	{
		_wheelComp.setMaxSteerAngle(0.0);
	}
	if (_i == 0 || _i == 2)
	{
		_wheelComp.setTrackSide(GM3D_EPhysicsTrackSide.Left);
	}
	else
	{
		_wheelComp.setTrackSide(GM3D_EPhysicsTrackSide.Right);
	}
	_wheelNode.addComponent(_wheelComp);
	wheelComps[_i] = _wheelComp;
}

// Configure engine and transmission response for a rugged, high-torque
// off-road SUV.
carPowertrain = new GM3D_PhysicsVehiclePowertrainComponent();
carPowertrain.setMaxTorque(1900.0);
carPowertrain.setMinRPM(900.0);
carPowertrain.setMaxRPM(14000.0);
carPowertrain.setShiftUpRPM(12500.0);
carPowertrain.setShiftDownRPM(4500.0);
carPowertrain.setFinalDriveRatio(2.5);
carPowertrain.setGearCount(5);
carPowertrain.setGearRatio(0, 4.5);
carPowertrain.setGearRatio(1, 2.8);
carPowertrain.setGearRatio(2, 1.8);
carPowertrain.setGearRatio(3, 1.2);
carPowertrain.setGearRatio(4, 0.85);
carPowertrain.setReverseGearRatio(-4.0);
carPowertrain.setClutchStrength(12.0);
carPowertrain.setAutomaticTransmission(true);
vehicleNode.addComponent(carPowertrain);

// Configure differentials (front and rear).
carDiffFront = new GM3D_PhysicsVehicleDifferentialComponent();
carDiffFront.setLeftWheelIndex(0);
carDiffFront.setRightWheelIndex(1);
vehicleNode.addComponent(carDiffFront);

carDiffRear = new GM3D_PhysicsVehicleDifferentialComponent();
carDiffRear.setLeftWheelIndex(2);
carDiffRear.setRightWheelIndex(3);
vehicleNode.addComponent(carDiffRear);

// Create vehicle component.
carVehicle = new GM3D_PhysicsVehicleComponent();
vehicleNode.addComponent(carVehicle);

for (var _i = 0; _i < array_length(wheelComps); _i++)
{
	carVehicle.addWheel(wheelComps[_i]);
}
carVehicle.setControllerType(GM3D_EPhysicsVehicleControllerType.Wheeled);
carVehicle.setPowertrain(carPowertrain);
carVehicle.addDifferential(carDiffFront);
carVehicle.addDifferential(carDiffRear);

// Register vehicle with physics world after scene is synced.
scene.update(0.0);
physicsWorld.syncScene();
physicsWorld.addVehicle(carVehicle);
physicsWorld.setVehicleTransmissionMode(carVehicle, true);
physicsWorld.setVehicleTargetGear(carVehicle, 1);

// Scatter many trees across the terrain for visual interest, each resting
// exactly on the terrain surface with its own collision.
treeNodes = [];
var _treeGridSpacing = 30.0;
var _treeScale = 2.0;
var _terrainMinX = -_terrainHalfWidth + _terrainSampleSpacing;
var _terrainMaxX = _terrainHalfWidth - _terrainSampleSpacing;
var _terrainMinZ = -_terrainHalfDepth + _terrainSampleSpacing;
var _terrainMaxZ = _terrainHalfDepth - _terrainSampleSpacing;

var _treeBoundingBox = (assetTree != undefined) ? assetTree.getBoundingBox() : undefined;
var _treePineBoundingBox = (assetTreePine != undefined) ? assetTreePine.getBoundingBox() : undefined;

var _treeIndex = 0;
for (var _tx = _terrainMinX; _tx <= _terrainMaxX; _tx += _treeGridSpacing)
{
	for (var _tz = _terrainMinZ; _tz <= _terrainMaxZ; _tz += _treeGridSpacing)
	{
		// Randomize placement within each grid cell so it doesn't look uniform.
		var _offsetX = (_treeGridSpacing * 0.4) * (random(1.0) - 0.5);
		var _offsetZ = (_treeGridSpacing * 0.4) * (random(1.0) - 0.5);
		var _finalX = _tx + _offsetX;
		var _finalZ = _tz + _offsetZ;

		var _ty = terrainComponent.getHeightAtWorld(_finalX, _finalZ);

		// Alternate tree types.
		var _isPine = (_treeIndex % 3 != 0);
		var _assetTree = _isPine ? assetTreePine : assetTree;
		var _selectedTreeBoundingBox = _isPine ? _treePineBoundingBox : _treeBoundingBox;
		if (_assetTree == undefined || _selectedTreeBoundingBox == undefined)
		{
			_treeIndex++;
			continue;
		}

		var _treeBoundsMin = _selectedTreeBoundingBox.min;
		var _treeBoundsMax = _selectedTreeBoundingBox.max;
		var _treeScaleVec = new GM3D_Vec3(_treeScale);
		var _treeVisualOffset = new GM3D_Vec3(
			-(_treeBoundsMin.x + _treeBoundsMax.x) * 0.5 * _treeScale,
			-_treeBoundsMin.y * _treeScale,
			-(_treeBoundsMin.z + _treeBoundsMax.z) * 0.5 * _treeScale
		);

		var _treeNode = sampleSpawnStaticSceneShape(
			scene,
			_assetTree,
			new GM3D_Vec3(_finalX, _ty, _finalZ),
			_treeScaleVec,
			GM3D_EPhysicsShapeType.ConvexHull,
			random(360.0),
			_treeVisualOffset
		);

		if (_treeNode != undefined)
		{
			array_push(treeNodes, _treeNode);
		}

		_treeIndex++;
	}
}

// Register the trees' static bodies/shapes with physics. PhysicsBody/Shape
// components are pure data; nothing reactively registers them with Jolt,
// only PhysicsWorld.syncScene()/addVehicle() do (a one-time scan of nodes
// that exist at call time). The earlier syncScene() call above ran before
// these tree nodes existed, so without this second call the trees would
// keep valid ConvexHull shape data that Jolt never actually sees.
scene.update(0.0);
physicsWorld.syncScene();
