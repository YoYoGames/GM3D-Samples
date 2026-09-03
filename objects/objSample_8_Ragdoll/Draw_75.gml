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
var _colX = 20.0;
var _lblX = _colX + _kw + 8.0;
var _rowY = 90.0;
var _rowStep = 6.0;

// Draw ragdoll controls.
draw_sprite_ext(sprKeyboardR, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Full-body ragdoll");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardQ, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Left arm ragdoll");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardE, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Restore animation");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardP, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Throw crate");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardS, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Physics debug");
_rowY += _kw + _rowStep;

if (!ragdollAdded)
{
	draw_set_color(make_colour_rgb(230, 120, 120));
	draw_text(_colX, _rowY + _kw * 0.5, "Ragdoll setup failed.");
	_rowY += _kw + _rowStep;
}

// Restore draw settings.
draw_set_color(_colorPrev);
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_font(_fontPrev);
