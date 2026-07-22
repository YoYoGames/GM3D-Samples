////////////////////////////////////////////////////////////////////////////////
//
// Animation helpers for sample objects.
//
////////////////////////////////////////////////////////////////////////////////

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
