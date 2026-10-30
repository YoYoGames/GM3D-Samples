////////////////////////////////////////////////////////////////////////////////
//
// This sample showcases static-only navmesh baking, queries, and debug draw.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

sampleTitle = "Navigation";
sampleDesc = "Terrain pathfinding with a small crowd of randomly wandering agents";

// Navigation mesh and debug state.
navMesh = undefined;
navigationComponent = undefined;
navigationWorld = undefined;
navigationWanderers = [];
navigationSpawnPositions = [];
navBuild = undefined;
navDebugVisible = true;
navDrawPolygons = true;
navDrawEdges = true;
navDrawPaths = true;
navDepthTest = false;

// Player and crowd movement tuning.
navigationPlayerWalkSpeed = 2.8;
navigationPlayerRunSpeed = 4.8;
navigationWandererBaseSpeed = 1.4;
navigationPlayerSpeed = navigationPlayerWalkSpeed;
navigationGroundOffset = 0.0;
navGoalGroundOffset = 0.0;

// Follow-camera tuning.
camOcclusionMask = GM3D_EPhysicsLayer.Static;
camFixedYaw = 38.0;
camClosePitch = 34.0;
camFarPitch = 50.0;
camDistanceMin = 7.0;
camDistanceMax = 15.0;
camZoomTarget = 0.45;
camZoomCurrent = camZoomTarget;
camZoomStep = 0.08;
camSmooth = 8.0;
camObstructionLerpSpeed = 24.0;
camRecoveryLerpSpeed = 7.0;
camCollisionPadding = 0.15;
camCurrentDistance = lerp(camDistanceMin, camDistanceMax, camZoomCurrent);
camPosition = new GM3D_Vec3();

// Runtime navigation status.
navigationMoving = false;
navStatusText = "Preparing navigation...";

// Load real mesh assets for obstacles and the moving demonstration objects.
// The walkable surface itself is provided by a static TerrainComponent.
assetRock = loadScene("kenney_platformer-kit/rocks.glb");
assetTree = loadScene("kenney_platformer-kit/tree-pine.glb");
assetCharacter = loadScene("kenney_mini-characters/character-female-b.glb");

// Create the orbit camera, lighting, and environment.
var _camera = createCamera(scene, "navigationCamera");
camNode = _camera.node;
camComponent = _camera.component;
camComponent.setFar(150.0);
createDirLight(scene, "navigationSun", new GM3D_Vec3(0.35, 0.85, 0.3), c_white);
createEnvVolume(scene, "navigationEnv", new GM3D_Vec3(500.0), make_colour_rgb(64, 72, 88));

// Create a centered heightfield. Terrain geometry is extracted directly from
// the TerrainComponent, so this sample exercises the terrain navigation path.
var _terrainSpacing = 0.5;
var _terrainHeightScale = 2.0;
terrainResource = new GM3D_Terrain(
	sprHeightmap,
	0,
	new GM3D_Vec3(_terrainSpacing, _terrainHeightScale, _terrainSpacing)
);
var _terrainWidth = (terrainResource.widthSamples - 1) * _terrainSpacing;
var _terrainDepth = (terrainResource.depthSamples - 1) * _terrainSpacing;
navigationBoundsMinX = -_terrainWidth * 0.5 + 1.0;
navigationBoundsMaxX = _terrainWidth * 0.5 - 1.0;
navigationBoundsMinZ = -_terrainDepth * 0.5 + 1.0;
navigationBoundsMaxZ = _terrainDepth * 0.5 - 1.0;
terrainNode = scene.createNode("navigationTerrain");
terrainNode.setLocalPosition(new GM3D_Vec3(-_terrainWidth * 0.5, 0.0, -_terrainDepth * 0.5));
terrainResource.setSplatmap(sprite_get_texture(sprSplatmap, 0));
terrainResource.setColormap(sprite_get_texture(sprColormap, 0));
// Match the terrain + vehicle sample's terrain materials exactly.
terrainResource.layers[0].setBaseColorTexture(sprite_get_texture(sprCheckerboard, 1));
terrainResource.layers[1].setBaseColorTexture(sprite_get_texture(sprCheckerboard, 2));
terrainResource.layers[2].setBaseColorTexture(sprite_get_texture(sprCheckerboard, 3));
terrainResource.layers[3].setBaseColorTexture(sprite_get_texture(sprCheckerboard, 4));
terrainResource.layers[4].setEnabled(false);
var _terrainLayerRepeatMeters = 5.0;
var _terrainLayerRepeat = new GM3D_Vec2(
	1.0 / _terrainLayerRepeatMeters,
	1.0 / _terrainLayerRepeatMeters
);
for (var _layerIdx = 0; _layerIdx < 5; ++_layerIdx)
{
	terrainResource.layers[_layerIdx].setTextureRepeat(_terrainLayerRepeat);
}
terrainResource.layers[1].setTextureOffset(new GM3D_Vec2(1.0, 1.0));
terrainComponent = new GM3D_TerrainComponent(terrainResource);
terrainNode.addComponent(terrainComponent);

// Provide a terrain collider for click-to-move ray picking. The navigation
// agent itself remains a visual waypoint follower rather than a physics body.
physicsWorld = new GM3D_PhysicsWorld(scene, {
	maxBodies : 256,
	fixedTimeStep : 1.0 / 60.0,
	maxSubSteps : 4,
});
physicsWorld.setGravity(new GM3D_Vec3(0.0, -9.81, 0.0));
physicsWorld.setDebugDrawEnabled(false);
terrainBody = new GM3D_PhysicsBodyComponent();
terrainBody.setMotionType(GM3D_EPhysicsMotionType.Static);
terrainBody.setLayer(GM3D_EPhysicsLayer.Static);
terrainShape = new GM3D_PhysicsShapeComponent();
terrainShape.setShapeType(GM3D_EPhysicsShapeType.HeightField);
terrainShape.setTerrainHeightSource(terrainResource);
terrainShape.setFriction(1.0);
terrainNode.addComponent(terrainBody);
terrainNode.addComponent(terrainShape);

// Add visible obstacles. They are intentionally real mesh nodes rather than
// physics-only shapes, so the geometry extractor can see them. Each asset is
// placed from its source bounds so its lowest vertex rests on the terrain.
_placeOnTerrain = function(_node, _asset, _x, _z, _scale)
{
	var _surfaceY = terrainComponent.getHeightAtWorld(_x, _z);
	if (_asset != undefined)
	{
		var _bounds = _asset.getBoundingBox();
		_surfaceY -= _bounds.min.y * _scale;
	}
	_node.setLocalScale(new GM3D_Vec3(_scale));
	_node.setLocalPosition(new GM3D_Vec3(_x, _surfaceY, _z));
};

obstacleNodes = [];
for (var _i = 0; _i < 3; ++_i)
{
	var _rock = scene.createNode("navigationRock" + string(_i));
	if (assetRock != undefined)
	{
		assetRock.spawnInto(scene, _rock);
	}
	_placeOnTerrain(_rock, assetRock, -3.5 + _i * 3.5, 1.5, 0.8);
	array_push(obstacleNodes, _rock);
}

for (var _treeIdx = 0; _treeIdx < 2; ++_treeIdx)
{
	var _tree = scene.createNode("navigationTree" + string(_treeIdx));
	if (assetTree != undefined)
	{
		assetTree.spawnInto(scene, _tree);
	}
	_placeOnTerrain(_tree, assetTree, -4.0 + _treeIdx * 8.0, -2.5, 0.9);
	array_push(obstacleNodes, _tree);
}

// Mark every static root before its descendants. This is required by the
// SceneGraph hierarchy validation while edit mode is enabled.
scene.setEditMode(GM3D_ESceneEditMode.Node);
var _markStatic = function(_root)
{
	if (_root == undefined)
	{
		return;
	}
	_root.setStatic(true);
	_root.forEachNode(function(_node)
	{
		_node.setStatic(true);
	});
};
_markStatic(terrainNode);
for (var _staticIdx = 0; _staticIdx < array_length(obstacleNodes); ++_staticIdx)
{
	_markStatic(obstacleNodes[_staticIdx]);
}

// Finalize transforms before taking the explicit navigation snapshot.
scene.update(0.0);
scene.setEditMode(GM3D_ESceneEditMode.None);
navigationWorld = new GM3D_NavigationWorld(scene);
navBuild = GM3D_NavMesh.build(scene, {
	agentRadius : 0.6,
	agentHeight : 2.0,
	maximumSlopeDegrees : 45.0,
	maximumClimb : 0.3,
	cellSize : 0.15,
	cellHeight : 0.10
});

if (navBuild.status == GM3D_ENavMeshBuildStatus.Success)
{
	navMesh = navBuild.navMesh;
	if (!navigationWorld.setNavMesh(navMesh))
	{
		navMesh.destroy();
		navMesh = undefined;
		navStatusText = "Navigation mesh does not support the agent settings";
	}
	else
	{
		navigationWorld.setDebugQueryRecordingEnabled(navDebugVisible);
		scene.setNavMeshDebugSettings({
			enabled : navDebugVisible,
			drawPolygons : true,
			drawEdges : true,
			drawQueryPoints : true,
			drawProjectedPoints : true,
			drawAgentTargets : true,
			drawDesiredVelocities : true,
			drawPaths : true,
			depthTestEnabled : true,
			polygonAlpha : 0.28
		});
		navStatusText = "Navigation mesh ready";
	}
}
else
{
	navStatusText = "Navigation build failed";
}

navigationPickRandomPoint = function(_origin, _minimumDistance, _maximumDistance, _separatedFrom, _minimumSeparation)
{
	if (navMesh == undefined)
	{
		return undefined;
	}

	var _extent = new GM3D_Vec3(1.0, 3.0, 1.0);
	for (var _attempt = 0; _attempt < 256; ++_attempt)
	{
		var _x = random_range(navigationBoundsMinX, navigationBoundsMaxX);
		var _z = random_range(navigationBoundsMinZ, navigationBoundsMaxZ);
		var _acceptable = true;

		if (_origin != undefined)
		{
			var _dx = _x - _origin.x;
			var _dz = _z - _origin.z;
			var _distanceSquared = _dx * _dx + _dz * _dz;
			if (_distanceSquared < _minimumDistance * _minimumDistance
				|| _distanceSquared > _maximumDistance * _maximumDistance)
			{
				_acceptable = false;
			}
		}

		if (_acceptable && _separatedFrom != undefined)
		{
			for (var _otherIdx = 0; _otherIdx < array_length(_separatedFrom); ++_otherIdx)
			{
				var _otherPosition = _separatedFrom[_otherIdx];
				var _otherDx = _x - _otherPosition.x;
				var _otherDz = _z - _otherPosition.z;
				if (_otherDx * _otherDx + _otherDz * _otherDz
					< _minimumSeparation * _minimumSeparation)
				{
					_acceptable = false;
					break;
				}
			}
		}

		if (!_acceptable)
		{
			continue;
		}

		var _candidate = new GM3D_Vec3(
			_x,
			terrainComponent.getHeightAtWorld(_x, _z),
			_z
		);
		if (navigationWorld.isNavigable(_candidate, _extent))
		{
			return _candidate;
		}
	}

	return undefined;
};

// Dynamic agents stay non-static. The navigation world moves them over the
// shared baked mesh.
agentNode = scene.createNode("navigationComponent");
avatarAnimComp = undefined;
avatarIdleAnim = 0;
avatarWalkAnim = 0;
avatarRunAnim = 0;
avatarAnimCurrent = -1;
characterVisualRoot = undefined;
if (assetCharacter != undefined)
{
	var _characterRoot = assetCharacter.spawnInto(scene, agentNode);
	characterVisualRoot = _characterRoot;
	if (_characterRoot != undefined)
	{
		avatarAnimComp = _characterRoot.findAnimationComponent();
		if (avatarAnimComp != undefined && assetCharacter.animationCount > 0)
		{
			avatarIdleAnim = findAnimIndex(assetCharacter, "idle");
			avatarWalkAnim = findAnimIndex(assetCharacter, "walk");
			if (avatarWalkAnim == avatarIdleAnim)
			{
				avatarWalkAnim = findAnimIndex(assetCharacter, "run");
			}
			avatarRunAnim = findAnimIndex(assetCharacter, "run");
			if (avatarRunAnim == avatarWalkAnim)
			{
				avatarRunAnim = findAnimIndex(assetCharacter, "sprint");
			}
		}
	}
}
var _agentX = -5.0;
var _agentZ = -4.0;
if (assetCharacter != undefined)
{
	var _characterBounds = assetCharacter.getBoundingBox();
	navigationGroundOffset = -_characterBounds.min.y;
}
agentNode.setLocalPosition(new GM3D_Vec3(
	_agentX,
	terrainComponent.getHeightAtWorld(_agentX, _agentZ) + navigationGroundOffset,
	_agentZ
));
agentStart = agentNode.getWorldPosition();

// The destination is logical only. It is set by clicking the terrain rather
// than represented by a coin or another moving scene object.
goalNode = scene.createNode("navigationDestination");
var _goalX = 5.0;
var _goalZ = 4.0;
goalNode.setLocalPosition(new GM3D_Vec3(
	_goalX,
	terrainComponent.getHeightAtWorld(_goalX, _goalZ),
	_goalZ
));

scene.update(0.0);
physicsWorld.syncScene();
if (navMesh != undefined)
{
	navigationComponent = new GM3D_NavigationComponent();
	agentNode.addComponent(navigationComponent);
	navigationWorld.setSettings(navigationComponent, {
		speed : navigationPlayerWalkSpeed,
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
	navigationWorld.requestTarget(navigationComponent, goalNode.getWorldPosition());
}

navigationSpawnPositions = [agentStart];
if (navMesh != undefined && assetCharacter != undefined)
{
	for (var _wandererIdx = 0; _wandererIdx < 5; ++_wandererIdx)
	{
		var _spawnPosition = navigationPickRandomPoint(
			agentStart,
			2.0,
			8.0,
			navigationSpawnPositions,
			1.8
		);
		if (_spawnPosition == undefined)
		{
			show_debug_message("Navigation sample could not find a walkable spawn for a wandering agent.");
			continue;
		}

		var _wandererNode = scene.createNode("navigationWanderer" + string(_wandererIdx));
		_wandererNode.setLocalPosition(new GM3D_Vec3(
			_spawnPosition.x,
			_spawnPosition.y + navigationGroundOffset,
			_spawnPosition.z
		));
		var _wandererVisual = assetCharacter.spawnInto(scene, _wandererNode);
		var _wandererAnimation = undefined;
		if (_wandererVisual != undefined)
		{
			_wandererVisual.setLocalScale(new GM3D_Vec3(random_range(0.9, 1.1)));
			_wandererAnimation = _wandererVisual.findAnimationComponent();
		}

		var _wandererComponent = new GM3D_NavigationComponent();
		_wandererNode.addComponent(_wandererComponent);
		var _wandererSpeed = navigationWandererBaseSpeed;
		if (!navigationWorld.setSettings(_wandererComponent, {
			speed : _wandererSpeed,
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
		}))
		{
			show_debug_message("Navigation sample rejected wandering-agent settings.");
		}

		var _wandererTarget = navigationPickRandomPoint(_spawnPosition, 4.0, 18.0, undefined, 0.0);
		if (_wandererTarget == undefined)
		{
			_wandererTarget = _spawnPosition;
		}
		if (!navigationWorld.requestTarget(_wandererComponent, _wandererTarget))
		{
			show_debug_message("Navigation sample rejected a random wandering destination.");
		}

		if (_wandererAnimation != undefined && assetCharacter.animationCount > 0 && avatarIdleAnim >= 0)
		{
			_wandererAnimation.setEnabled(true);
			_wandererAnimation.setTime(0.0);
			_wandererAnimation.play(avatarIdleAnim, true);
		}

		array_push(navigationSpawnPositions, _spawnPosition);
		array_push(navigationWanderers, {
			node : _wandererNode,
			visualRoot : _wandererVisual,
			component : _wandererComponent,
			animation : _wandererAnimation,
			speed : _wandererSpeed,
			retryTimer : 0.0,
			currentAnimation : avatarIdleAnim
		});
	}
}

// Initialize a fixed world-oriented follow camera. Its yaw never rotates
// around the arena; only the character's position is followed.
var _initialFocus = agentNode.getWorldPosition();
var _initialPitch = degtorad(lerp(camClosePitch, camFarPitch, camZoomCurrent));
var _initialYaw = degtorad(camFixedYaw);
var _initialHorizontal = cos(_initialPitch) * camCurrentDistance;
camPosition = new GM3D_Vec3(
	_initialFocus.x + sin(_initialYaw) * _initialHorizontal,
	_initialFocus.y + 1.0 + sin(_initialPitch) * camCurrentDistance,
	_initialFocus.z + cos(_initialYaw) * _initialHorizontal
);
camNode.setLocalPosition(camPosition);
var _initialLookDir = (new GM3D_Vec3()).subVectors(
	camPosition,
	new GM3D_Vec3(_initialFocus.x, _initialFocus.y + 1.0, _initialFocus.z)
);
camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_initialLookDir));
