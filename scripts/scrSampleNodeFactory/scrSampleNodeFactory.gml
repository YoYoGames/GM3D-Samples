////////////////////////////////////////////////////////////////////////////////
//
// Node and camera construction helpers for sample objects.
//
////////////////////////////////////////////////////////////////////////////////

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
	_component.setShadowEnabled(true);
	_component.setShadowResolution(2048);
	_component.setShadowDistance(20.0);
	_component.setShadowNormalOffset(0.05);

	_node.setLocalRotation(GM3D_Quaternion.fromLookRotation(_direction));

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

	_component.setSize(_size);
	_component.setAmbientColor(_color);

	return {
		node: _node,
		component: _component,
	};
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
	_camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_lookDir));
}

