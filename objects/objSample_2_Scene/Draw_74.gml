var _alphaPrev = draw_get_alpha();

// Shade the currently active split-screen viewport
if (split)
{
	var _activeComponent =
		(camIdx == 0) ? camComp0 : camComp1;
	var _activeRect = _activeComponent.getScreenRect();
	var _guiWidth = display_get_gui_width();
	var _guiHeight = display_get_gui_height();

	var _x1 = floor(_activeRect[0] * _guiWidth);
	var _y1 = floor(_activeRect[1] * _guiHeight);
	var _x2 = ceil((_activeRect[0] + _activeRect[2]) * _guiWidth) - 1;
	var _y2 = ceil((_activeRect[1] + _activeRect[3]) * _guiHeight) - 1;

	draw_set_alpha(0.5);
	for (var i = 0; i < 2; ++i)
	{
		draw_rectangle(_x1 + i + 1, _y1 + i + 1, _x2 - i, _y2 - i, true);
	}
	draw_set_alpha(_alphaPrev);
}
