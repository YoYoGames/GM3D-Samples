////////////////////////////////////////////////////////////////////////////////
//
// This sample showcases ragdoll physics with throwable crates.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

sampleTitle = "Ragdoll Playground";
sampleDesc = "Ragdolls, limb control, animation blending, and throwable crates";

launchCooldown = 0.0;
// Ragdoll impact tuning.
minHitSpeed = 1.5;
hitLaunchScale = 0.6;

// Load assets.
assetCharacter = loadScene("kenney_mini-characters/character-female-b.glb");
assetGround = loadScene("kenney_platformer-kit/platform.glb");
assetImpactor = loadScene("kenney_blaster-kit_2.1/crate-medium.glb");

// Use the character height as the scene scale reference.
characterHeight = 0.72;
if (assetCharacter != undefined)
{
	var _characterBounds = assetCharacter.getBoundingBox();
	var _characterBoundsMin = _characterBounds.min;
	var _characterBoundsMax = _characterBounds.max;
	characterHeight = max(_characterBoundsMax.y - _characterBoundsMin.y, 0.25);
}

// Use character scale for impact thresholds.
minHitSpeed = characterHeight * 2.0;
hitLaunchScale = characterHeight * 0.9;

// Create the orbit camera.
var _camera = createCamera(scene, "ragdollCamera");
camNode = _camera.node;
camComponent = _camera.component;
camComponent.setFar(200.0);
camOrbitAngle = 200.0;
camOrbitRadius = characterHeight * 3.6;
camOrbitHeight = characterHeight * 1.15;
camOrbitCenter = new GM3D_Vec3(0.0, characterHeight * 0.55, 0.0);
camOrbitSpeedDegPerSec = 10.0;
orbitCamera(camNode, camOrbitCenter, camOrbitRadius, camOrbitHeight, camOrbitAngle);

createDirLight(scene, "ragdollSun", new GM3D_Vec3(0.35, 0.85, 0.3), c_white);

var _env = createEnvVolume(scene, "ragdollEnv", new GM3D_Vec3(500.0), make_colour_rgb(60, 60, 70));

// Initialize the physics world.
physicsWorld = new GM3D_PhysicsWorld(scene, {
	maxBodies : 1024,
	fixedTimeStep : 1.0 / 60.0,
	maxSubSteps : 4,
});
physicsWorld.setGravity(new GM3D_Vec3(0.0, -9.81, 0.0));
physicsDebugDraw = false;
physicsWorld.setDebugDrawEnabled(physicsDebugDraw);
// Draw physics debug shapes without depth testing.
physicsWorld.setDebugDrawZTestEnable(false);

// Create the ground plane and matching collider.
var _groundMeshSize = 1.0;
var _groundMeshTop = 0.195;
if (assetGround != undefined)
{
	var _groundBounds = assetGround.getBoundingBox();
	var _groundBoundsMin = _groundBounds.min;
	var _groundBoundsMax = _groundBounds.max;
	_groundMeshSize = max(
		_groundBoundsMax.x - _groundBoundsMin.x,
		_groundBoundsMax.z - _groundBoundsMin.z,
		0.001
	);
	_groundMeshTop = _groundBoundsMax.y;
}

var _groundArenaSize = characterHeight * 4.5;
var _groundScale = _groundArenaSize / _groundMeshSize;
var _groundTopLocal = _groundMeshTop * _groundScale;

groundNode = scene.createNode("ground");
if (assetGround != undefined)
{
	assetGround.spawnInto(scene, groundNode);
}
groundNode.setLocalScale(new GM3D_Vec3(_groundScale));
groundNode.setLocalPosition(new GM3D_Vec3(0.0, -_groundTopLocal, 0.0));

var _groundBody = new GM3D_PhysicsBodyComponent();
_groundBody.setMotionType(GM3D_EPhysicsMotionType.Static);
_groundBody.setLayer(GM3D_EPhysicsLayer.Static);
groundNode.addComponent(_groundBody);
var _groundShape = new GM3D_PhysicsShapeComponent();
_groundShape.setShapeType(GM3D_EPhysicsShapeType.Box);
// Convert the world thickness to local space.
var _groundHalfThickness = (characterHeight * 0.25) / _groundScale;
_groundShape.setHalfExtents(new GM3D_Vec3(_groundMeshSize * 0.5, _groundHalfThickness, _groundMeshSize * 0.5));
// Compound child offsets remain local to the physics node, so convert the asset-space offset to the node's scaled space.
_groundShape.setLocalOffset(new GM3D_Vec3(0.0, (_groundMeshTop - _groundHalfThickness) * _groundScale, 0.0));
groundNode.addComponent(_groundShape);
scene.update(0.0);
physicsWorld.addNode(groundNode);

// Create the character at floor level.
characterNode = scene.createNode("ragdollCharacter");
characterNode.setLocalPosition(new GM3D_Vec3());
avatarRoot = (assetCharacter != undefined) ? assetCharacter.spawnInto(scene, characterNode) : undefined;

avatarAnimComp = undefined;
if (avatarRoot != undefined)
{
	avatarAnimComp = avatarRoot.findAnimationComponent();
	if (avatarAnimComp != undefined && assetCharacter.animationCount > 0)
	{
		var _idleAnim = findAnimIndex(assetCharacter, "idle");
		avatarAnimComp.setEnabled(true);
		avatarAnimComp.setTime(0.0);
		avatarAnimComp.setSpeed(1.0);
		avatarAnimComp.play(_idleAnim, true);
	}
}

skinnedMeshRootNode = (avatarRoot != undefined) ? findSkinnedMeshNode(avatarRoot) : undefined;

ragdollComp = new GM3D_RagdollComponent();
ragdollAdded = false;
ragdollStateDisplay = GM3D_ERagdollState.Animated;
if (skinnedMeshRootNode != undefined)
{
	ragdoll = createSampleHumanoidRagdoll();
	ragdollComp.setRagdoll(ragdoll);
	characterNode.addComponent(ragdollComp);
	scene.update(0.0);
	ragdollAdded = physicsWorld.addRagdoll(characterNode, skinnedMeshRootNode);
}

// Trigger a full ragdoll when any bone takes a hard hit.
rootBoneNode = (ragdollAdded) ? ragdollComp.getBoneNode(0) : undefined;
if (ragdollAdded)
{
	var _boneCount = ragdollComp.boneCount;
	for (var _i = 0; _i < _boneCount; _i++)
	{
		var _boneNode = ragdollComp.getBoneNode(_i);
		if (_boneNode == undefined)
		{
			continue;
		}

		var _boneBody = _boneNode.findPhysicsBodyComponent();
		if (_boneBody == undefined)
		{
			continue;
		}

		_boneBody.addContactCallback(method(id, function(_event)
		{
			if (_event.impactVelocity < minHitSpeed)
			{
				return;
			}

			if (physicsWorld.getRagdollState(characterNode) != GM3D_ERagdollState.Animated)
			{
				return;
			}

			physicsWorld.setRagdollState(characterNode, GM3D_ERagdollState.Simulating);

			if (rootBoneNode != undefined)
			{
				var _launchImpulse = new GM3D_Vec3(
					_event.normal.x * _event.impactVelocity * hitLaunchScale,
					_event.normal.y * _event.impactVelocity * hitLaunchScale + characterHeight * 0.55,
					_event.normal.z * _event.impactVelocity * hitLaunchScale
				);
				physicsWorld.addLinearImpulseAtPoint(rootBoneNode, _launchImpulse, _event.point);
			}
		}), GM3D_EPhysicsContactEventMask.Enter);
	}
}

// Configure the throwable crates and fit them to the character scale.
var _crateMeshMin = new GM3D_Vec3(-0.52, -0.02, -0.5);
var _crateMeshMax = new GM3D_Vec3(0.27, 0.21, 0.5);
if (assetImpactor != undefined)
{
	var _crateBounds = assetImpactor.getBoundingBox();
	_crateMeshMin = _crateBounds.min;
	_crateMeshMax = _crateBounds.max;
}

var _crateMeshLongest = max(
	_crateMeshMax.x - _crateMeshMin.x,
	_crateMeshMax.y - _crateMeshMin.y,
	_crateMeshMax.z - _crateMeshMin.z,
	0.001
);
crateScale = (characterHeight * 0.5) / _crateMeshLongest;

// Keep the crate shape in local space.
crateHalfExtents = new GM3D_Vec3(
	(_crateMeshMax.x - _crateMeshMin.x) * 0.5,
	(_crateMeshMax.y - _crateMeshMin.y) * 0.5,
	(_crateMeshMax.z - _crateMeshMin.z) * 0.5
);
crateShapeOffset = new GM3D_Vec3(
	(_crateMeshMin.x + _crateMeshMax.x) * 0.5,
	(_crateMeshMin.y + _crateMeshMax.y) * 0.5,
	(_crateMeshMin.z + _crateMeshMax.z) * 0.5
);

// Despawn crates by lifetime while staying within the body budget.
crates = [];
crateLifetime = 6.0;
crateSafetyLimit = 400;
crateSpawnIndex = 0;

// Remove an expired crate.
_despawnCrate = function (_index)
{
	var _crate = crates[_index];
	if (_crate.node != undefined)
	{
		physicsWorld.removeNode(_crate.node);
		_crate.node.destroy(true);
	}
	array_delete(crates, _index, 1);
};

// Spawn and launch a crate.
_launchCrate = function ()
{
	if (assetImpactor == undefined)
	{
		return;
	}

	// Keep the live crate count within the body budget.
	while (array_length(crates) >= crateSafetyLimit)
	{
		_despawnCrate(0);
	}

	var _node = scene.createNode("impactorCrate_" + string(crateSpawnIndex++));
	if (_node == undefined)
	{
		return;
	}

	assetImpactor.spawnInto(scene, _node);
	_node.setLocalScale(new GM3D_Vec3(crateScale));

	// Vary the spawn position and rotation.
	var _sideZ = random_range(-0.55, 0.55) * characterHeight;
	var _spawnY = characterHeight * random_range(0.45, 0.85);
	_node.setLocalPosition(new GM3D_Vec3(characterHeight * 1.9, _spawnY, _sideZ));

	var _yaw = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(random(360.0)));
	_node.setLocalRotation(_yaw.normalizeSafe(0.000001));

	var _body = new GM3D_PhysicsBodyComponent();
	_body.setMotionType(GM3D_EPhysicsMotionType.Dynamic);
	_body.setLayer(GM3D_EPhysicsLayer.Debris);
	// Keep the crate light enough to move the ragdoll.
	_body.setMass(2.0);
	_body.setStartAwake(true);
	_node.addComponent(_body);

	var _shape = new GM3D_PhysicsShapeComponent();
	_shape.setShapeType(GM3D_EPhysicsShapeType.Box);
	_shape.setHalfExtents(crateHalfExtents);
	// Compound child offsets remain local to the physics node, so convert the asset-space center to the node's scaled space.
	_shape.setLocalOffset(new GM3D_Vec3(
		crateShapeOffset.x * crateScale,
		crateShapeOffset.y * crateScale,
		crateShapeOffset.z * crateScale
	));
	_node.addComponent(_shape);

	// Register the body after updating the scene.
	scene.update(0.0);
	physicsWorld.addNode(_node);

	// Aim at the character's torso.
	var _target = new GM3D_Vec3(0.0, characterHeight * 0.55, 0.0);
	var _aim = (new GM3D_Vec3()).subVectors(_target, _node.getWorldPosition());
	if (_aim.lengthSq() > 0.000001)
	{
		_aim.normalize();
	}

	var _speed = characterHeight * random_range(6.0, 8.0);
	physicsWorld.setLinearVelocity(_node, new GM3D_Vec3(
		_aim.x * _speed,
		_aim.y * _speed + characterHeight * 0.5,
		_aim.z * _speed
	));

	// Add spin for tumbling.
	physicsWorld.setAngularVelocity(_node, new GM3D_Vec3(
		random_range(-6.0, 6.0),
		random_range(-6.0, 6.0),
		random_range(-6.0, 6.0)
	));

	array_push(crates, { node : _node, ttl : crateLifetime });
};

scene.update(0.0);
physicsWorld.syncScene();
