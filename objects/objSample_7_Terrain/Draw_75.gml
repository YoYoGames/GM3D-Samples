// Save draw settings before drawing controls.
var _colorPrev = draw_get_color();
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();
var _fontPrev = draw_get_font();

// Configure the controls overlay.
draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_middle);
draw_set_font(objMain.fontSmall);

var _ks = 0.35;
var _kw = 64.0 * _ks;
var _kstr = _kw + 2.0;
var _colX = 20.0;
var _lblX = _colX + _kw * 3.0 + 8.0;
var _rowY = 90.0;
var _rowStep = 6.0;

// Draw character controls.
if (!inVehicle)
{
	draw_sprite_ext(sprKeyboardW, 0, _colX + _kstr, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardA, 0, _colX, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardS, 0, _colX + _kstr, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardD, 0, _colX + _kstr * 2.0, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + (_kw + _kstr) * 0.5, "Move");
	_rowY += _kw + _kstr + _rowStep;

	draw_sprite_ext(sprKeyboardSpace, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Jump");
	_rowY += _kw + _rowStep;

	draw_sprite_ext(sprKeyboardShift, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Walk");
	_rowY += _kw + _rowStep;
}

// Draw vehicle controls.
if (inVehicle)
{
	draw_sprite_ext(sprKeyboardW, 0, _colX + _kstr, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardA, 0, _colX, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardS, 0, _colX + _kstr, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardD, 0, _colX + _kstr * 2.0, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + (_kw + _kstr) * 0.5, "Drive");
	_rowY += _kw + _kstr + _rowStep;

	draw_sprite_ext(sprKeyboardSpace, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Handbrake");
	_rowY += _kw + _rowStep;

	draw_sprite_ext(sprKeyboardR, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Reset vehicle");
	_rowY += _kw + _rowStep;
}

// Draw the enter/exit prompt when available.
if (inVehicle || vehicleInRangeOfCharacter)
{
	draw_sprite_ext(sprKeyboardE, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, inVehicle ? "Exit vehicle" : "Enter vehicle");
	_rowY += _kw + _rowStep;
}

// Draw shared controls.
draw_sprite_ext(sprKeyboardP, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Physics debug");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprMouseRight, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Mouselook");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprMouseScroll, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Zoom");

// Restore draw settings.
draw_set_color(_colorPrev);
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_font(_fontPrev);
