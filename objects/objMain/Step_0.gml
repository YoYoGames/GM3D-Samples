////////////////////////////////////////////////////////////////////////////////
// Update UI

var _guiWidth = display_get_gui_width();
var _guiHeight = display_get_gui_height();
var _btnSize = 64.0;
var _btnY = _guiHeight - 96.0;
var _centerX = _guiWidth * 0.5;

btnLeft.width = _btnSize;
btnLeft.height = _btnSize;
btnLeft.x = _centerX - 220.0;
btnLeft.y = _btnY;

btnRight.width = _btnSize;
btnRight.height = _btnSize;
btnRight.x = _centerX + 156.0;
btnRight.y = _btnY;

btnLeft.update();
btnRight.update();

////////////////////////////////////////////////////////////////////////////////
// Switch between samples with arrow keys

if (keyboard_check_pressed(vk_left))
{
	shiftSample(-1);
	audio_play_sound(sndClick, 0, false);
}

if (keyboard_check_pressed(vk_right))
{
	shiftSample(1);
	audio_play_sound(sndClick, 0, false);
}
