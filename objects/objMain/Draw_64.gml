var _guiWidth = display_get_gui_width();
var _guiHeight = display_get_gui_height();
var _centerX = _guiWidth * 0.5;

// Save draw settings
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();
var _colorPrev = draw_get_color();
var _alphaPrev = draw_get_alpha();
var _fontPrev = undefined;
try
{
	_fontPrev = draw_get_font();
}
catch (_e)
{
	_fontPrev = undefined;
}

// Check if fonts are valid (skip setting if not)
var _useFonts = (fontLarge >= 0) && (fontMedium >= 0) && (fontSmall >= 0);

// Get current sample info
var _sample = instance_find(objSample, 0);
var _title = (_sample != noone) ? _sample.sampleTitle : "";
var _desc = (_sample != noone) ? _sample.sampleDesc : "";

////////////////////////////////////////////////////////////////////////////////
// Top header

var _headerH = 80;
var _headerPadT = 10;
draw_set_alpha(0.85);
draw_set_color(make_color_rgb(10, 14, 28));
draw_rectangle(0, 0, _guiWidth, _headerH, false);
draw_set_alpha(1.0);

draw_set_color(c_white);
draw_set_halign(fa_center);
draw_set_valign(fa_top);

if (_useFonts) draw_set_font(fontLarge);
draw_text(_centerX, _headerPadT, "GM3D Sample");

if (_useFonts) draw_set_font(fontSmall);
draw_text(_centerX, _headerPadT + 38, _desc);

////////////////////////////////////////////////////////////////////////////////
// Bottom navigation bar

draw_set_alpha(0.75);
draw_set_color(make_color_rgb(8, 10, 16));
draw_rectangle(0, _guiHeight - 124, _guiWidth, _guiHeight, false);
draw_set_alpha(1.0);

btnLeft.draw();
btnRight.draw();

draw_set_color(c_white);
draw_set_halign(fa_center);
draw_set_valign(fa_middle);

if (_useFonts) draw_set_font(fontMedium);
draw_text(
	_centerX,
	_guiHeight - 80,
	string(sampleIdx + 1) + " / " + string(array_length(samples))
);

if (_useFonts) draw_set_font(fontSmall);
draw_text(_centerX, _guiHeight - 50, _title);

////////////////////////////////////////////////////////////////////////////////
// FPS counter

if (_useFonts) draw_set_font(fontSmall);
draw_set_halign(fa_right);
draw_set_valign(fa_top);
draw_set_color(make_color_rgb(180, 190, 200));
draw_text(_guiWidth - 12, _headerPadT, string(fps_real) + " fps");

// Reset draw settings
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_color(_colorPrev);
draw_set_alpha(_alphaPrev);
if (_fontPrev != undefined && _useFonts)
{
	try
	{
		draw_set_font(_fontPrev);
	}
	catch (_e)
	{
		// Silently ignore font restore errors
	}
}
