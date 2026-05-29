////////////////////////////////////////////////////////////////////////////////
//
// Helper functions for objMain.
//
////////////////////////////////////////////////////////////////////////////////

/// @func gotoSample(_targetIndex)
///
/// @desc Goes to the sample with specified index.
///
/// @param {Real} _targetIndex The index of the sample to go to.
///
/// @self objMain
function gotoSample(_targetIndex)
{
	with (objSample)
	{
		instance_destroy();
	}

	sampleIdx = _targetIndex;
	var _newSample = instance_create_depth(0.0, 0.0, 0, samples[sampleIdx]);

	// Make sure scene is updated before render if we call this function mid-frame
	_newSample.scene.update(0.0);
}

/// @func shiftSample(_increment)
///
/// @desc Increments the current sample index and goes to it.
///
/// @param {Real} _increment The value to increment the current sample index by.
///
/// @self objMain
function shiftSample(_increment)
{
	var _sampleCount = array_length(samples);
	if (_sampleCount <= 0)
	{
		return;
	}

	var _targetIndex =
		((sampleIdx + _increment) mod _sampleCount + _sampleCount) mod _sampleCount;

	if (_targetIndex == sampleIdx)
	{
		return;
	}

	gotoSample(_targetIndex);
}
