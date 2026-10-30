// Save draw settings before drawing the navigation controls.
var _colorPrev = draw_get_color();
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();
var _fontPrev = draw_get_font();

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_middle);
draw_set_font(objMain.fontSmall);

var _ks = 0.35;
var _kw = 64.0 * _ks;
var _colX = 20.0;
var _lblX = _colX + _kw * 3.0 + 8.0;
var _rowY = 90.0;
var _rowStep = 6.0;

// Show only the controls needed to explore the sample.
draw_text(_colX, _rowY + _kw * 0.5, "Click the terrain to choose a destination");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardShift, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Hold to run");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprMouseScroll, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Zoom camera");

if (navMesh == undefined)
{
	draw_set_color(make_colour_rgb(255, 170, 120));
	draw_text(_colX, _rowY + _kw + _rowStep, "Navigation unavailable");
}

draw_set_color(_colorPrev);
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_font(_fontPrev);
