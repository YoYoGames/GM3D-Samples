// Update split-screen toggle UI
btnSplit.update();

// Toggle split-screen mode and synchronize camera ownership
if (keyboard_check_pressed(ord("P")))
{
	split = !split;

	if (split)
	{
		secPos = camPos.clone();
		secYaw = camYaw;
		secPitch = camPitch;
	}
	else if (camIdx == 1)
	{
		camPos = secPos.clone();
		camYaw = secYaw;
		camPitch = secPitch;
	}

	if (split)
	{
		camComp0.setEnabled(true);
		camComp0.setScreenRect([0.0, 0.0, 0.5, 1.0]);
		camComp0.setOrder(0);
		camComp0.setAlpha(1.0);

		camComp1.setEnabled(true);
		camComp1.setScreenRect([0.5, 0.0, 0.5, 1.0]);
		camComp1.setOrder(1);
		camComp1.setAlpha(1.0);
	}
	else
	{
		camIdx = 0;

		camComp0.setEnabled(true);
		camComp0.setScreenRect([0.0, 0.0, 1.0, 1.0]);
		camComp0.setOrder(0);
		camComp0.setAlpha(1.0);

		camComp1.setEnabled(false);
		camComp1.setScreenRect([0.0, 0.0, 0.0, 0.0]);
		camComp1.setOrder(1);
		camComp1.setAlpha(0.0);
	}

	audio_play_sound(sndClick, 0, false);
	audio_play_sound(sndClick, 0, false);
}

// Switch which camera receives look and movement input
if (split && keyboard_check_pressed(vk_tab))
{
	camIdx = 1 - camIdx;
	audio_play_sound(sndClick, 0, false);
}

// Apply mouse-look to the currently active camera
if (camIdx == 0)
{
	var _look = applyMouselook(
		camYaw,
		camPitch,
		sense
	);
	camYaw = _look.yawDegrees;
	camPitch = _look.pitchDegrees;
}
else
{
	var _look = applyMouselook(
		secYaw,
		secPitch,
		sense
	);
	secYaw = _look.yawDegrees;
	secPitch = _look.pitchDegrees;
}

// Gather movement input in camera-local space
if (camIdx == 0)
{
	camPos = moveCam(
		camPos,
		camYaw,
		camPitch,
		camSpeed,
		fast
	);
}
else
{
	secPos = moveCam(
		secPos,
		secYaw,
		secPitch,
		camSpeed,
		fast
	);
}

// Push both controller states into scene nodes
setCamera(
	camNode0,
	camPos,
	camYaw,
	camPitch
);

setCamera(
	camNode1,
	secPos,
	secYaw,
	secPitch
);

// Flush inherited scene updates after camera transforms
event_inherited();
