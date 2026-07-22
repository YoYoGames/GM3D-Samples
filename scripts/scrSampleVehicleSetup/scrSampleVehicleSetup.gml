////////////////////////////////////////////////////////////////////////////////
//
// Vehicle setup helpers for sample objects.
//
////////////////////////////////////////////////////////////////////////////////

/// @func sampleSpawnConeWithPhysics(_scene, _coneAsset, _x, _z, _scale)
///
/// @desc Spawns one dynamic cone with a convex hull collider.
///
/// @param {Struct.GM3D_Scene} _scene Scene where the cone is spawned.
/// @param {Struct.GM3D_Scene|Undefined} _coneAsset Cone source scene.
/// @param {Real} _x World x position.
/// @param {Real} _z World z position.
/// @param {Real} _scale Uniform visual scale.
///
/// @return {Struct.GM3D_Node|Undefined} Spawned cone node, or undefined.
function sampleSpawnConeWithPhysics(_scene, _coneAsset, _x, _z, _scale)
{
	if (_coneAsset == undefined)
	{
		return undefined;
	}

	var _cone = _coneAsset.spawnInto(_scene, undefined);
	if (_cone == undefined)
	{
		return undefined;
	}

	_cone.setLocalPosition(new GM3D_Vec3(_x, 0.03, _z));
	_cone.setLocalScale(new GM3D_Vec3(_scale));

	var _body = new GM3D_PhysicsBodyComponent();
	_body.setMotionType(GM3D_EPhysicsMotionType.Dynamic);
	_body.setLayer(GM3D_EPhysicsLayer.Default);
	_body.setMass(2.0);
	_body.setLinearDamping(0.15);
	_body.setAngularDamping(0.35);

	var _shape = new GM3D_PhysicsShapeComponent();
	_shape.setShapeType(GM3D_EPhysicsShapeType.ConvexHull);
	_shape.setFriction(0.95);
	_shape.setRestitution(0.05);

	_cone.addComponent(_body);
	_cone.addComponent(_shape);
	return _cone;
}

/// @func sampleSpawnConeLoopWithPhysics(_scene, _coneAsset, _centerX, _centerZ)
///
/// @desc Spawns a two-ring cone layout around the provided center.
///
/// @param {Struct.GM3D_Scene} _scene Scene where cones are spawned.
/// @param {Struct.GM3D_Scene|Undefined} _coneAsset Cone source scene.
/// @param {Real} _centerX Track center x.
/// @param {Real} _centerZ Track center z.
function sampleSpawnConeLoopWithPhysics(_scene, _coneAsset, _centerX, _centerZ)
{
	var _outerRX = 30.0;
	var _outerRZ = 86.0;
	var _innerRX = 21.0;
	var _innerRZ = 77.0;
	var _segments = 96;

	for (var _i = 0; _i < _segments; ++_i)
	{
		var _t = (2.0 * pi * _i) / _segments;
		var _cx = cos(_t);
		var _sz = sin(_t);

		var _outerX = _centerX + _outerRX * _cx;
		var _outerZ = _centerZ + _outerRZ * _sz;
		sampleSpawnConeWithPhysics(_scene, _coneAsset, _outerX, _outerZ, 0.82);

		var _innerX = _centerX + _innerRX * _cx;
		var _innerZ = _centerZ + _innerRZ * _sz;
		sampleSpawnConeWithPhysics(_scene, _coneAsset, _innerX, _innerZ, 0.82);
	}
}

/// @func sampleGetWheelDimensionsFromMesh(_wheelNode[, _defaultRadius[, _defaultWidth]])
///
/// @desc Estimates wheel radius and width from mesh bounds and world scale.
///
/// @param {Struct.GM3D_Node|Undefined} _wheelNode Wheel node to inspect.
/// @param {Real} [_defaultRadius] Radius fallback when mesh data is missing.
/// @param {Real} [_defaultWidth] Width fallback when mesh data is missing.
///
/// @return {Struct} Struct containing radius and width.
function sampleGetWheelDimensionsFromMesh(
	_wheelNode,
	_defaultRadius = 0.33,
	_defaultWidth = 0.24
)
{
	if (_wheelNode == undefined)
	{
		return { radius : _defaultRadius, width : _defaultWidth };
	}

	var _meshComp = _wheelNode.getMeshComponent();
	_meshComp ??= _wheelNode.getSkinnedMeshComponent();

	if (_meshComp == undefined)
	{
		return { radius : _defaultRadius, width : _defaultWidth };
	}

	var _mesh = _meshComp.getMesh();
	if (_mesh == undefined)
	{
		return { radius : _defaultRadius, width : _defaultWidth };
	}

	var _bounds = _mesh.getBoundingBox();
	if (_bounds == undefined)
	{
		return { radius : _defaultRadius, width : _defaultWidth };
	}

	var _bbMin = _bounds.min;
	var _bbMax = _bounds.max;
	var _sizeX = abs(_bbMax.x - _bbMin.x);
	var _sizeY = abs(_bbMax.y - _bbMin.y);
	var _sizeZ = abs(_bbMax.z - _bbMin.z);

	var _diameter = max(_sizeX, max(_sizeY, _sizeZ));
	var _width = min(_sizeX, min(_sizeY, _sizeZ));
	if (_diameter <= 0.0001 || _width <= 0.0001)
	{
		return { radius : _defaultRadius, width : _defaultWidth };
	}

	var _scale = _wheelNode.getWorldScale();
	var _sx = max(abs(_scale.x), 0.0001);
	var _sy = max(abs(_scale.y), 0.0001);
	var _sz = max(abs(_scale.z), 0.0001);

	var _diameterScale = max(_sx, max(_sy, _sz));
	var _widthScale = min(_sx, min(_sy, _sz));

	return {
		radius : max(0.08, 0.5 * _diameter * _diameterScale),
		width : max(0.08, _width * _widthScale)
	};
}
