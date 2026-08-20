////////////////////////////////////////////////////////////////////////////////
//
// Physics setup helpers for sample objects.
//
////////////////////////////////////////////////////////////////////////////////

/// @func sampleSpawnVisual(_scene, _src, _position, _scale[, _yawDeg])
///
/// @desc Spawns a source scene into the target scene with transform applied.
///
/// @param {Struct.GM3D_Scene} _scene Scene where the source is spawned.
/// @param {Struct.GM3D_Scene|Undefined} _src Source scene to spawn.
/// @param {Struct.GM3D_Vec3} _position Spawn position.
/// @param {Struct.GM3D_Vec3} _scale Local scale for the spawned root.
/// @param {Real} [_yawDeg] Local yaw in degrees.
///
/// @return {Struct.GM3D_Node|Undefined} Spawned root node, or undefined.
function sampleSpawnVisual(_scene, _src, _position, _scale, _yawDeg = 0.0)
{
	if (_src == undefined)
	{
		return undefined;
	}

	var _root = _src.spawnInto(_scene, undefined);
	if (_root == undefined)
	{
		return undefined;
	}

	_root.setLocalPosition(_position);
	_root.setLocalScale(_scale);

	var _rot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_yawDeg));
	_root.setLocalRotation(_rot.normalizeSafe(0.000001));

	return _root;
}

/// @func sampleSpawnStaticBox(_scene, _src, _position, _visualScale, _halfExtents[, _yawDeg[, _visualOffset]])
///
/// @desc Spawns a static physics node with an optional visual and box collider.
///
/// @param {Struct.GM3D_Scene} _scene Scene where the node is created.
/// @param {Struct.GM3D_Scene|Undefined} _src Optional visual source scene.
/// @param {Struct.GM3D_Vec3} _position Collider world position.
/// @param {Struct.GM3D_Vec3} _visualScale Scale applied to the visual root.
/// @param {Struct.GM3D_Vec3} _halfExtents Box half extents.
/// @param {Real} [_yawDeg] Yaw in degrees.
/// @param {Struct.GM3D_Vec3|Real|Undefined} [_visualOffset] Visual local offset.
///
/// @return {Struct.GM3D_Node|Undefined} Created node, or undefined.
function sampleSpawnStaticBox(
	_scene,
	_src,
	_position,
	_visualScale,
	_halfExtents,
	_yawDeg = 0.0,
	_visualOffset = undefined
)
{
	var _node = _scene.createNode("physicsStatic");
	if (_node == undefined)
	{
		return undefined;
	}

	var _visualLocalOffset = _visualOffset;
	if (_visualLocalOffset == undefined)
	{
		_visualLocalOffset = new GM3D_Vec3();
	}
	else if (is_real(_visualLocalOffset))
	{
		_visualLocalOffset = new GM3D_Vec3(0.0, _visualLocalOffset, 0.0);
	}

	_node.setLocalPosition(_position);
	_node.setLocalScale(new GM3D_Vec3(1.0));

	var _rot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_yawDeg));
	_node.setLocalRotation(_rot.normalizeSafe(0.000001));

	if (_src != undefined)
	{
		var _visualRoot = _src.spawnInto(_scene, _node);
		if (_visualRoot != undefined)
		{
			_visualRoot.setLocalPosition(_visualLocalOffset);
			_visualRoot.setLocalScale(_visualScale);
		}
	}

	var _body = new GM3D_PhysicsBodyComponent();
	_body.setMotionType(GM3D_EPhysicsMotionType.Static);
	_body.setLayer(GM3D_EPhysicsLayer.Static);
	_body.setStartAwake(false);

	var _shape = new GM3D_PhysicsShapeComponent();
	_shape.setShapeType(GM3D_EPhysicsShapeType.Box);
	_shape.setHalfExtents(_halfExtents);
	_shape.setFriction(0.95);
	_shape.setRestitution(0.0);

	_node.addComponent(_body);
	_node.addComponent(_shape);

	return _node;
}

/// @func sampleSpawnStaticSceneShape(_scene, _src, _position, _visualScale, _shapeType[, _yawDeg[, _visualOffset]])
///
/// @desc Spawns a static physics node with scene-driven collider geometry.
///
/// @param {Struct.GM3D_Scene} _scene Scene where the node is created.
/// @param {Struct.GM3D_Scene|Undefined} _src Source scene for visuals.
/// @param {Struct.GM3D_Vec3} _position Collider world position.
/// @param {Struct.GM3D_Vec3} _visualScale Scale applied to the visual root.
/// @param {Real} _shapeType Physics shape enum value.
/// @param {Real} [_yawDeg] Yaw in degrees.
/// @param {Struct.GM3D_Vec3|Real|Undefined} [_visualOffset] Visual local offset.
///
/// @return {Struct.GM3D_Node|Undefined} Created node, or undefined.
function sampleSpawnStaticSceneShape(
	_scene,
	_src,
	_position,
	_visualScale,
	_shapeType,
	_yawDeg = 0.0,
	_visualOffset = undefined
)
{
	if (_src == undefined)
	{
		return undefined;
	}

	var _node = _scene.createNode("physicsStatic");
	if (_node == undefined)
	{
		return undefined;
	}

	var _visualLocalOffset = _visualOffset;
	if (_visualLocalOffset == undefined)
	{
		_visualLocalOffset = new GM3D_Vec3();
	}
	else if (is_real(_visualLocalOffset))
	{
		_visualLocalOffset = new GM3D_Vec3(0.0, _visualLocalOffset, 0.0);
	}

	_node.setLocalPosition(_position);
	_node.setLocalScale(new GM3D_Vec3(1.0));

	var _rot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_yawDeg));
	_node.setLocalRotation(_rot.normalizeSafe(0.000001));

	var _visualRoot = _src.spawnInto(_scene, _node);
	if (_visualRoot == undefined)
	{
		return undefined;
	}

	_visualRoot.setLocalPosition(_visualLocalOffset);
	_visualRoot.setLocalScale(_visualScale);

	var _body = new GM3D_PhysicsBodyComponent();
	_body.setMotionType(GM3D_EPhysicsMotionType.Static);
	_body.setLayer(GM3D_EPhysicsLayer.Static);
	_body.setStartAwake(false);

	var _shape = new GM3D_PhysicsShapeComponent();
	_shape.setShapeType(_shapeType);
	_shape.setFriction(0.95);
	_shape.setRestitution(0.0);

	_node.addComponent(_body);
	_node.addComponent(_shape);

	return _node;
}

/// @func sampleSpawnCoinPickup(_scene, _coinAsset, _coinBoundingBox, _coinIndex, _position[, _coinScale[, _triggerRadius]])
///
/// @desc Spawns a visual coin and trigger body pair for pickup interactions.
///
/// @param {Struct.GM3D_Scene} _scene Scene where the pickup is spawned.
/// @param {Struct.GM3D_Scene|Undefined} _coinAsset Coin source scene.
/// @param {Struct|Undefined} _coinBoundingBox Optional coin bounds object.
/// @param {Real} _coinIndex Pickup index for naming.
/// @param {Struct.GM3D_Vec3} _position Spawn position.
/// @param {Real} [_coinScale] Visual scale factor.
/// @param {Real} [_triggerRadius] Trigger collider radius.
///
/// @return {Struct|Undefined} Struct with node and body fields, or undefined.
function sampleSpawnCoinPickup(
	_scene,
	_coinAsset,
	_coinBoundingBox,
	_coinIndex,
	_position,
	_coinScale = 0.9,
	_triggerRadius = 0.42
)
{
	if (_coinAsset == undefined)
	{
		return undefined;
	}

	var _node = _scene.createNode("coinPickup_" + string(_coinIndex));
	if (_node == undefined)
	{
		return undefined;
	}

	_node.setLocalPosition(_position);
	_node.setLocalScale(new GM3D_Vec3(1.0));

	var _visualRoot = _coinAsset.spawnInto(_scene, _node);
	if (_visualRoot == undefined)
	{
		_node.destroy();
		return undefined;
	}

	var _visualOffset = new GM3D_Vec3();
	if (_coinBoundingBox != undefined)
	{
		var _boundsMin = _coinBoundingBox.min;
		var _boundsMax = _coinBoundingBox.max;
		_visualOffset = new GM3D_Vec3(
			-(_boundsMin.x + _boundsMax.x) * 0.5 * _coinScale,
			-(_boundsMin.y + _boundsMax.y) * 0.5 * _coinScale,
			-(_boundsMin.z + _boundsMax.z) * 0.5 * _coinScale
		);
	}

	_visualRoot.setLocalPosition(_visualOffset);
	_visualRoot.setLocalScale(new GM3D_Vec3(_coinScale));

	var _light = new GM3D_LightComponent();
	_light.setType(GM3D_ELightType.Point);
	_light.setColor(make_colour_rgb(255, 201, 94));
	_light.setIntensity(2.2);
	_light.setRange(3.6);
	_node.addComponent(_light);

	var _body = new GM3D_PhysicsBodyComponent();
	_body.setMotionType(GM3D_EPhysicsMotionType.Static);
	_body.setLayer(GM3D_EPhysicsLayer.Trigger);
	_body.setIsSensor(true);
	_body.setStartAwake(false);

	var _shape = new GM3D_PhysicsShapeComponent();
	_shape.setShapeType(GM3D_EPhysicsShapeType.Sphere);
	_shape.setHalfExtents(new GM3D_Vec3(_triggerRadius));
	_shape.setFriction(0.0);
	_shape.setRestitution(0.0);

	_node.addComponent(_body);
	_node.addComponent(_shape);

	return {
		node : _node,
		body : _body,
	};
}

/// @func sampleSetSubtreeMeshesEnabled(_root, _enabled)
///
/// @desc Enables or disables all mesh and skinned-mesh components in a node's
/// subtree. Used to hide/show a spawned visual root, since SceneNode has no
/// direct visibility toggle.
///
/// @param {Struct.GM3D_SceneNode} _root Root node of the subtree to toggle.
/// @param {Bool} _enabled Whether meshes in the subtree should render.
function sampleSetSubtreeMeshesEnabled(_root, _enabled)
{
	// Anonymous functions here do not capture enclosing locals, so bind the
	// flag onto a struct and pass it as the callback's self context instead.
	var _context = { enabled : _enabled };
	_root.forEachNode(method(_context, function (_node)
	{
		var _meshComps = _node.getMeshComponents();
		for (var _i = 0; _i < array_length(_meshComps); _i++)
		{
			_meshComps[_i].setEnabled(enabled);
		}

		var _skinnedMeshComp = _node.getSkinnedMeshComponent();
		if (_skinnedMeshComp != undefined)
		{
			_skinnedMeshComp.setEnabled(enabled);
		}
	}));
}
