////////////////////////////////////////////////////////////////////////////////
//
// Helper functions for sample objects (parent objSample).
//
////////////////////////////////////////////////////////////////////////////////

////////////////////////////////////////////////////////////////////////////////
// Scene

/// @func loadScene(_fileName)
///
/// @desc Loads a glTF scene from disk, assigns sample shaders, freezes the
/// scene source, and tracks it for cleanup.
///
/// @param {String} _fileName Relative path to the glTF file.
///
/// @return {Struct.GM3D_Scene|Undefined} Frozen loaded scene, or undefined
/// if loading failed.
///
/// @self objSample
function loadScene(_fileName)
{
	var _filePath;
	if(file_exists(_fileName)) {
		_filePath = _fileName;
	} else if(file_exists(working_directory +  _fileName)) {
		_filePath = working_directory +  _fileName;
	} else {
		return undefined;
	}
	var _scene = GM3D_Scene.loadGltf(_filePath);
	if (_scene == undefined)
	{
		return undefined;
	}

	assignShaders(_scene);
	_scene.freeze();
	array_push(assets, _scene);
	return _scene;
}

/// @func assignShaders(_scene)
///
/// @desc Assigns shaders to all materials in a scene. Optionally uses
/// instanced shader variants.
///
/// @param {Struct.GM3D_Scene} _scene Scene to assign shaders to.
/// @param {Bool} [_instanced] Whether to use instanced shader variants.
/// Defaults to false.
///
/// @self objSample
function assignShaders(_scene, _instanced = false)
{
	var _nodes = _scene.getNodes();
	var _materials = _scene.getMaterials();

	var _staticShader = _instanced ? shStaticInstanced : shStatic;
	var _animatedShader = _instanced ? shAnimatedInstanced : shAnimated;

	// Assign static shader to all materials by default
	for (var _matIdx = 0; _matIdx < array_length(_materials); ++_matIdx)
	{
		var _material = _materials[_matIdx];
		_material.setShader(_staticShader);
	}

	// Override with animated shader for nodes with skinned mesh components
	for (var _nodeIdx = 0; _nodeIdx < array_length(_nodes); ++_nodeIdx)
	{
		var _node = _nodes[_nodeIdx];
		var _skinnedComp = _node.getSkinnedMeshComponent();
		if (_skinnedComp != undefined)
		{
			var _skinnedMat = _skinnedComp.getMaterial();
			if (_skinnedMat != undefined)
			{
				_skinnedMat.setShader(_animatedShader);
			}
		}
	}
}

/// @func getBounds(_scene)
///
/// @desc Computes an axis-aligned bounding box, center, extent, and radius for
/// all mesh geometry in the provided scene.
///
/// @param {Struct.GM3D_Scene} _scene Scene to evaluate.
///
/// @return {Struct} Bounds result containing min, max, center, extent, and
/// radius.
function getBounds(_scene)
{
	var _boundsMin = new GM3D_Vec3(infinity, infinity, infinity);
	var _boundsMax = new GM3D_Vec3(-infinity, -infinity, -infinity);

	var _nodes = _scene.getNodes();
	for (var _nodeIdx = 0; _nodeIdx < array_length(_nodes); ++_nodeIdx)
	{
		var _node = _nodes[_nodeIdx];
		var _worldMatrix = _node.getWorldMatrix();
		var _meshes = _node.getMeshes();

		for (var _meshIdx = 0; _meshIdx < array_length(_meshes); ++_meshIdx)
		{
			var _mesh = _meshes[_meshIdx];
			var _localMin = _mesh.getBoundingBoxMin();
			var _localMax = _mesh.getBoundingBoxMax();
			if (_localMin == undefined || _localMax == undefined)
			{
				continue;
			}

			for (var ix = 0; ix < 2; ++ix)
			{
				for (var iy = 0; iy < 2; ++iy)
				{
					for (var iz = 0; iz < 2; ++iz)
					{
						var _localX = (ix == 0) ? _localMin.x : _localMax.x;
						var _localY = (iy == 0) ? _localMin.y : _localMax.y;
						var _localZ = (iz == 0) ? _localMin.z : _localMax.z;
						var _worldPoint = _worldMatrix.transformPoint(new GM3D_Vec3(_localX, _localY, _localZ));

						_boundsMin.x = min(_boundsMin.x, _worldPoint.x);
						_boundsMin.y = min(_boundsMin.y, _worldPoint.y);
						_boundsMin.z = min(_boundsMin.z, _worldPoint.z);
						_boundsMax.x = max(_boundsMax.x, _worldPoint.x);
						_boundsMax.y = max(_boundsMax.y, _worldPoint.y);
						_boundsMax.z = max(_boundsMax.z, _worldPoint.z);
					}
				}
			}
		}
	}

	if (_boundsMin.x == infinity)
	{
		_boundsMin = new GM3D_Vec3(-1.0, -1.0, -1.0);
		_boundsMax = new GM3D_Vec3(1.0, 1.0, 1.0);
	}

	var _center = new GM3D_Vec3(
		(_boundsMin.x + _boundsMax.x) * 0.5,
		(_boundsMin.y + _boundsMax.y) * 0.5,
		(_boundsMin.z + _boundsMax.z) * 0.5
	);

	var _extent = new GM3D_Vec3(
		_boundsMax.x - _boundsMin.x,
		_boundsMax.y - _boundsMin.y,
		_boundsMax.z - _boundsMin.z
	);

	var _radius = _extent.length() * 0.5;

	return {
		min: _boundsMin,
		max: _boundsMax,
		center: _center,
		extent: _extent,
		radius: _radius,
	};
}


////////////////////////////////////////////////////////////////////////////////
// Nodes

/// @func createCamera(_scene, _name[, _screenRect])
///
/// @desc Creates a camera node and component in the provided scene configured for
/// screen rendering.
///
/// @param {Struct.GM3D_Scene} _scene Scene where the camera node is created.
/// @param {String} _name Name of the camera node.
/// @param {Struct|Array} [_screenRect] Normalized viewport rectangle. Defaults to
/// [0, 0, 1, 1].
///
/// @return {Struct} Struct with created camera node and component fields.
function createCamera(_scene, _name, _screenRect = [0.0, 0.0, 1.0, 1.0])
{
	var _node = _scene.createNode(_name);
	var _component = new GM3D_CameraComponent();
	_node.addComponent(_component);

	_component.setFar(10000.0);
	_component.setScreenRect(_screenRect);

	return {
		node: _node,
		component: _component,
	};
}

/// @func createDirLight(_scene, _name, _direction, _color)
///
/// @desc Creates and orients a directional light in the provided scene.
///
/// @param {Struct.GM3D_Scene} _scene Scene where the light node is created.
/// @param {String} _name Name of the light node.
/// @param {Struct.GM3D_Vec3} _direction Light direction vector.
/// @param {Struct.GM3D_Vec3} _color Linear light color.
///
/// @return {Struct} Struct with created directional light node and component
/// fields.
function createDirLight(_scene, _name, _direction, _color)
{
	var _node = _scene.createNode(_name);
	var _component = new GM3D_LightComponent();
	_node.addComponent(_component);

	_component.setType(GM3D_ELightType.Directional);
	_component.setColor(_color);

	alignNode(_node, _direction);

	return {
		node: _node,
		component: _component,
	};
}

/// @func createEnvVolume(_scene, _name, _size, _color)
///
/// @desc Creates an environment volume component with ambient lighting.
///
/// @param {Struct.GM3D_Scene} _scene Scene where the volume node is created.
/// @param {String} _name Name of the environment node.
/// @param {Struct.GM3D_Vec3} _size Volume size (width, height, depth).
/// @param {Struct.GM3D_Vec3} _color Ambient color.
///
/// @return {Struct} Struct with created environment volume node and component
/// fields.
function createEnvVolume(_scene, _name, _size, _color)
{
	var _node = _scene.createNode(_name);
	var _component = new GM3D_EnvironmentVolumeComponent();
	_node.addComponent(_component);

	_component.setSize(_size.x, _size.y, _size.z);
	_component.setAmbientColor(_color);

	return {
		node: _node,
		component: _component,
	};
}

/// @func alignNode(_node, _direction)
///
/// @desc Rotates a scene node so its forward axis points toward the provided
/// direction.
///
/// @param {Struct.GM3D_Node} _node The node to rotate.
/// @param {Struct.GM3D_Vec3} _direction Direction vector.
function alignNode(_node, _direction)
{
	var _forward = _direction.clone();
	_forward.normalize();

	var _up = GM3D_Vec3.up();
	if (abs(_forward.dot(_up)) >= 0.999)
	{
		_up = GM3D_Vec3.forward();
	}

	var _rotation = GM3D_Quaternion.fromLookRotation(_forward, _up);
	_node.setLocalRotation(_rotation.normalizeSafe(0.000001));
}

/// @func orbitCamera(_camNode, _orbitCenter, _orbitRadius, _orbitHeight, _orbitAngle)
///
/// @desc Positions and orients a camera in an orbit pattern around a center
/// point.
///
/// @param {Struct.GM3D_Node} _camNode The camera node to position.
/// @param {Struct.GM3D_Vec3} _orbitCenter Center point of the orbit.
/// @param {Real} _orbitRadius Radius distance from center.
/// @param {Real} _orbitHeight Height offset above center.
/// @param {Real} _orbitAngle Angle around the center in degrees.
function orbitCamera(
	_camNode,
	_orbitCenter,
	_orbitRadius,
	_orbitHeight,
	_orbitAngle
)
{
	var _camX = _orbitCenter.x + lengthdir_x(_orbitRadius, _orbitAngle);
	var _camY = _orbitCenter.y + _orbitHeight;
	var _camZ = _orbitCenter.z + lengthdir_y(_orbitRadius, _orbitAngle);

	var _camPos = new GM3D_Vec3(_camX, _camY, _camZ);
	_camNode.setLocalPosition(_camPos);

	var _lookDir = (new GM3D_Vec3()).subVectors(_camPos, _orbitCenter);
	alignNode(_camNode, _lookDir);
}

/// @func getForwardVec(_yaw, _pitch)
///
/// @desc Builds a forward direction vector from yaw and pitch angles.
///
/// @param {Real} _yaw Yaw angle in degrees.
/// @param {Real} _pitch Pitch angle in degrees.
///
/// @return {Struct.GM3D_Vec3} Forward unit direction derived from yaw and pitch.
///
/// @self objSample
function getForwardVec(_yaw, _pitch)
{
	var _yawRad = degtorad(_yaw);
	var _pitchRad = degtorad(_pitch);
	var _cosPitch = cos(_pitchRad);

	return new GM3D_Vec3(
		sin(_yawRad) * _cosPitch,
		sin(_pitchRad),
		-cos(_yawRad) * _cosPitch
	);
}

/// @func applyMouselook(_yaw, _pitch, _sense)
///
/// @desc Applies right-mouse drag input to yaw and pitch camera angles.
///
/// @param {Real} _yaw Current yaw angle in degrees.
/// @param {Real} _pitch Current pitch angle in degrees.
/// @param {Real} _sense Mouse-look sensitivity multiplier.
///
/// @return {Struct} Updated yawDegrees and pitchDegrees values.
///
/// @self objSample
function applyMouselook(_yaw, _pitch, _sense)
{
	if (!mouse_check_button(mb_right))
	{
		return {
			yawDegrees: _yaw,
			pitchDegrees: _pitch,
		};
	}

	return {
		yawDegrees: _yaw + window_mouse_get_delta_x() * _sense,
		pitchDegrees: clamp(
			_pitch + window_mouse_get_delta_y() * _sense,
			-85.0,
			85.0
		),
	};
}

/// @func buildBasis(_yaw, _pitch)
///
/// @desc Builds normalized planar forward and right vectors for free-look
/// movement from yaw and pitch angles.
///
/// @param {Real} _yaw Camera yaw angle in degrees.
/// @param {Real} _pitch Camera pitch angle in degrees.
///
/// @return {Struct} Struct containing forward and right vectors.
///
/// @self objSample
function buildBasis(_yaw, _pitch)
{
	var _forwardInput = getForwardVec(_yaw, _pitch);
	var _forwardPlanar = new GM3D_Vec3(_forwardInput.x, 0.0, _forwardInput.z);
	if (_forwardPlanar.lengthSq() <= 0.000001)
	{
		_forwardPlanar.set(1.0, 0.0, 0.0);
	}
	else
	{
		_forwardPlanar.normalize();
	}

	var _rightPlanar = new GM3D_Vec3(0.0, 0.0, 1.0);
	_rightPlanar.crossVectors(_forwardPlanar, GM3D_Vec3.up());
	if (_rightPlanar.lengthSq() <= 0.000001)
	{
		_rightPlanar.set(0.0, 0.0, 1.0);
	}
	else
	{
		_rightPlanar.normalize();
	}

	return {
		forward: _forwardPlanar,
		right: _rightPlanar,
	};
}

/// @func moveCam(_camPos, _yaw, _pitch, _speed, _fastMult)
///
/// @desc Applies keyboard movement input to a free-look camera controller
/// position in-place.
///
/// @param {Struct.GM3D_Vec3} _camPos Camera controller position.
/// @param {Real} _yaw Camera yaw angle in degrees.
/// @param {Real} _pitch Camera pitch angle in degrees.
/// @param {Real} _speed Base movement speed.
/// @param {Real} _fastMult Speed multiplier when shift is held.
///
/// @return {Struct.GM3D_Vec3} Updated camera position reference.
///
/// @self objSample
function moveCam(
	_camPos,
	_yaw,
	_pitch,
	_speed,
	_fastMult
)
{
	var _speedMult = keyboard_check(vk_shift) ? _fastMult : 1.0;
	var _stepLength = DELTA_SECONDS * _speed * _speedMult;
	var _moveForward = keyboard_check(ord("W")) - keyboard_check(ord("S"));
	var _moveRight = keyboard_check(ord("D")) - keyboard_check(ord("A"));
	var _moveUp = keyboard_check(ord("E")) - keyboard_check(ord("Q"));
	var _basis = buildBasis(_yaw, _pitch);

	_camPos.x -=
		(_basis.forward.x * _moveForward + _basis.right.x * _moveRight) * _stepLength;
	_camPos.z -=
		(_basis.forward.z * _moveForward + _basis.right.z * _moveRight) * _stepLength;
	_camPos.y += _moveUp * _stepLength;

	return _camPos;
}

/// @func setCamera(_camNode, _camPos, _yaw, _pitch)
///
/// @desc Pushes a free-look controller state into a scene camera node.
///
/// @param {Struct.GM3D_Node} _camNode Camera node to update.
/// @param {Struct.GM3D_Vec3} _camPos Camera controller position.
/// @param {Real} _yaw Camera yaw angle in degrees.
/// @param {Real} _pitch Camera pitch angle in degrees.
///
/// @self objSample
function setCamera(_camNode, _camPos, _yaw, _pitch)
{
	var _forward = getForwardVec(_yaw, _pitch);
	_camNode.setLocalPosition(_camPos);
	alignNode(_camNode, _forward);
}

////////////////////////////////////////////////////////////////////////////////
// Animations

/// @func findAnimComponent(_node)
///
/// @desc Recursively searches a node subtree for the first animation
/// component.
///
/// @param {Struct.GM3D_Node|Undefined} _node Root node to inspect.
///
/// @return {Struct.GM3D_AnimationComponent|Undefined} First animation component
/// found, or undefined when none exists.
function findAnimComponent(_node)
{
	if (_node == undefined)
	{
		return undefined;
	}

	var _directComp = _node.getAnimationComponent();
	if (_directComp != undefined)
	{
		return _directComp;
	}

	var _children = _node.getChildren();
	for (var i = 0; i < array_length(_children); ++i)
	{
		var _nestedComp = findAnimComponent(_children[i]);
		if (_nestedComp != undefined)
		{
			return _nestedComp;
		}
	}

	return undefined;
}

/// @func findAnimIndex(_scene, _name)
///
/// @desc Resolves an animation index by exact name match, then substring
/// match, otherwise falls back to index 0.
///
/// @param {Struct.GM3D_Scene} _scene Scene containing animation clips.
/// @param {String} _name Preferred animation name.
///
/// @return {Real} Selected animation index in the scene animation list.
function findAnimIndex(_scene, _name)
{
	var _animCount = _scene.animationCount;
	var _targetName = string_lower(string(_name));
	var _containsIdx = -1;

	for (var _animIndex = 0; _animIndex < _animCount; ++_animIndex)
	{
		var _anim = _scene.getAnimation(_animIndex);
		var _animName = string(_anim.path);

		var _nameLower = string_lower(_animName);
		if (_nameLower == _targetName)
		{
			return _animIndex;
		}

		if (_containsIdx < 0 && string_pos(_targetName, _nameLower) > 0)
		{
			_containsIdx = _animIndex;
		}
	}

	if (_containsIdx >= 0)
	{
		return _containsIdx;
	}

	return 0;
}
