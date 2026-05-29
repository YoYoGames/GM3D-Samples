// Save draw settings
var _colorPrev = draw_get_color();
var _alphaPrev = draw_get_alpha();
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();
var _fontPrev = draw_get_font();

// Configure shared UI text and icon layout
draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_middle);
draw_set_font(global.ui.fontSmall);

var _ks = 0.35;
var _kw = 64.0 * _ks;
var _kstr = _kw + 2.0;
var _colX = 20.0;
var _lblX = _colX + _kw * 3.0 + 8.0;
var _rowY = 90.0;
var _rowStep = 6.0;

// Draw movement and look controls
draw_sprite_ext(sprKeyboardW, 0, _colX + _kstr, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_sprite_ext(sprKeyboardA, 0, _colX, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
draw_sprite_ext(sprKeyboardS, 0, _colX + _kstr, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
draw_sprite_ext(sprKeyboardD, 0, _colX + _kstr * 2.0, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + (_kw + _kstr) * 0.5, "Move");
_rowY += _kw + _kstr + _rowStep;

draw_sprite_ext(sprKeyboardE, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_sprite_ext(sprKeyboardQ, 0, _colX + _kstr, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Up / Down");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprMouseRight, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Look");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardP, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, split ? "Split-screen: ON" : "Split-screen: OFF");
_rowY += _kw + _rowStep;

// Draw optional split-screen switching hint
if (split)
{
	draw_sprite_ext(sprKeyboardTab, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Switch active view");
}

// Draw the split-screen toggle button
draw_set_halign(fa_left);
draw_set_valign(fa_top);
splitBtn.draw();

// Highlight the active viewport when split-screen is enabled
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

	draw_set_alpha(1.0);
	draw_set_color(c_gray);
	for (var i = 0; i < 2; ++i)
	{
		draw_rectangle(_x1 + i + 1, _y1 + i + 1, _x2 - i, _y2 - i, true);
	}
}

// Restore draw settings
draw_set_color(_colorPrev);
draw_set_alpha(_alphaPrev);
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_font(_fontPrev);
