////////////////////////////////////////////////////////////////////////////////
//
// Camera math and input helpers for sample objects.
//
////////////////////////////////////////////////////////////////////////////////

/// @func moveCam(_camPos, _camNode, _speed, _fastMult)
///
/// @desc Applies keyboard movement input to a free-look camera controller
/// position using the camera node's current orientation.
///
/// @param {Struct.GM3D_Vec3} _camPos Camera controller position.
/// @param {Struct.GM3D_Node} _camNode Camera node that supplies movement axes.
/// @param {Real} _speed Base movement speed.
/// @param {Real} _fastMult Speed multiplier when shift is held.
///
/// @return {Struct.GM3D_Vec3} Updated camera position reference.
///
/// @self objSample
function moveCam(
	_camPos,
	_camNode,
	_speed,
	_fastMult
)
{
	var _speedMult = keyboard_check(vk_shift) ? _fastMult : 1.0;
	var _stepLength = DELTA_SECONDS * _speed * _speedMult;
	var _moveForward = keyboard_check(ord("W")) - keyboard_check(ord("S"));
	var _moveRight = keyboard_check(ord("D")) - keyboard_check(ord("A"));
	var _moveUp = keyboard_check(ord("E")) - keyboard_check(ord("Q"));
	var _forward = _camNode.getLocalForward();
	var _forwardPlanar = new GM3D_Vec3(_forward.x, 0.0, _forward.z);
	if (_forwardPlanar.lengthSq() <= 0.000001)
	{
		_forwardPlanar.set(0.0, 0.0, 1.0);
	}
	else
	{
		_forwardPlanar.normalize();
	}

	var _right = _camNode.getLocalRight();
	var _rightPlanar = new GM3D_Vec3(_right.x, 0.0, _right.z);
	if (_rightPlanar.lengthSq() <= 0.000001)
	{
		_rightPlanar.set(1.0, 0.0, 0.0);
	}
	else
	{
		_rightPlanar.normalize();
	}

	_camPos.x += (-_forwardPlanar.x * _moveForward + _rightPlanar.x * _moveRight) * _stepLength;
	_camPos.z += (-_forwardPlanar.z * _moveForward + _rightPlanar.z * _moveRight) * _stepLength;
	_camPos.y += _moveUp * _stepLength;

	return _camPos;
}
