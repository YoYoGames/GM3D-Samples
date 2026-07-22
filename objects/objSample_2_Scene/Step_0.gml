// Update split-screen toggle UI
btnSplit.update();

// Toggle split-screen mode and synchronize camera ownership
if (keyboard_check_pressed(ord("P")))
{
	split = !split;

	if (split)
	{
		secPos = camPos.clone();
		camNode1.setLocalPosition(secPos);
		camNode1.setLocalRotation(camNode0.getLocalRotation());
	}
	else if (camIdx == 1)
	{
		camPos = secPos.clone();
		camNode0.setLocalPosition(camPos);
		camNode0.setLocalRotation(camNode1.getLocalRotation());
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
	if (mouse_check_button(mb_right))
	{
		var _yawDelta = window_mouse_get_delta_x() * sense;
		camComp0.updateMouselook(_yawDelta, window_mouse_get_delta_y() * sense, -85.0, 85.0);
	}
}
else
{
	if (mouse_check_button(mb_right))
	{
		var _yawDelta = window_mouse_get_delta_x() * sense;
		camComp1.updateMouselook(_yawDelta, window_mouse_get_delta_y() * sense, -85.0, 85.0);
	}
}

// Gather movement input in camera-local space
if (camIdx == 0)
{
	camPos = moveCam(
		camPos,
		camNode0,
		camSpeed,
		fast
	);
}
else
{
	secPos = moveCam(
		secPos,
		camNode1,
		camSpeed,
		fast
	);
}

// Push controller positions into scene nodes. Camera rotations are updated by mouselook.
camNode0.setLocalPosition(camPos);
camNode1.setLocalPosition(secPos);

// Flush inherited scene updates after camera transforms
event_inherited();
