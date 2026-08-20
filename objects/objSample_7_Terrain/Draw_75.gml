// Save draw settings before drawing controls and telemetry.
var _colorPrev = draw_get_color();
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();
var _fontPrev = draw_get_font();

// Configure shared UI text and icon layout.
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

// Draw character movement controls.
if (!inVehicle)
{
	draw_sprite_ext(sprKeyboardW, 0, _colX + _kstr, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardA, 0, _colX, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardS, 0, _colX + _kstr, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardD, 0, _colX + _kstr * 2.0, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + (_kw + _kstr) * 0.5, "Move");
	_rowY += _kw + _kstr + _rowStep;

	draw_sprite_ext(sprKeyboardSpace, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Jump (Space twice for double jump)");
	_rowY += _kw + _rowStep;

	draw_sprite_ext(sprKeyboardShift, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Walk");
	_rowY += _kw + _rowStep;
}

// Draw vehicle controls (when in vehicle).
if (inVehicle)
{
	draw_sprite_ext(sprKeyboardW, 0, _colX + _kstr, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardA, 0, _colX, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardS, 0, _colX + _kstr, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_sprite_ext(sprKeyboardD, 0, _colX + _kstr * 2.0, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + (_kw + _kstr) * 0.5, "Throttle, Reverse/Brake, Steer");
	_rowY += _kw + _kstr + _rowStep;

	draw_sprite_ext(sprKeyboardSpace, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Handbrake");
	_rowY += _kw + _rowStep;

	draw_sprite_ext(sprKeyboardR, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	draw_text(_lblX, _rowY + _kw * 0.5, "Reset Vehicle");
	_rowY += _kw + _rowStep;
}

// Draw vehicle enter/exit prompt, only when the E key would actually do something.
if (inVehicle || vehicleInRangeOfCharacter)
{
	draw_sprite_ext(sprKeyboardE, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
	if (inVehicle)
	{
		draw_text(_lblX, _rowY + _kw * 0.5, "Exit Vehicle");
	}
	else
	{
		draw_text(_lblX, _rowY + _kw * 0.5, "Enter Vehicle");
	}
	_rowY += _kw + _rowStep;
}

// Draw other controls.
draw_sprite_ext(sprKeyboardP, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Toggle Physics Debug");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprMouseRight, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Mouselook");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprMouseScroll, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Zoom In/Out");
_rowY += _kw + _rowStep;

// Draw mode indicator (Character vs Vehicle).
_rowY += _kw * 0.5;
if (inVehicle)
{
	draw_set_color(make_colour_rgb(255, 200, 100));
	draw_text(_colX, _rowY, "MODE: Vehicle");

	var _speed = physicsWorld.getVehicleSpeedMPS(carVehicle) * 3.6;
	draw_text(_colX, _rowY + _kw + _rowStep, "Speed: " + string_format(_speed, 3, 1) + " km/h");
}
else
{
	draw_set_color(make_colour_rgb(100, 200, 255));
	draw_text(_colX, _rowY, "MODE: Character");
}

// Restore draw settings for downstream draw events.
draw_set_color(_colorPrev);
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_font(_fontPrev);
