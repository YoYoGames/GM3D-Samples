// Save draw settings before drawing FPS HUD and controls.
var _colorPrev = draw_get_color();
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();
var _fontPrev = draw_get_font();

// Configure shared overlay styling.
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

// Draw control guide.
draw_sprite_ext(sprKeyboardW, 0, _colX + _kstr, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_sprite_ext(sprKeyboardA, 0, _colX, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
draw_sprite_ext(sprKeyboardS, 0, _colX + _kstr, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
draw_sprite_ext(sprKeyboardD, 0, _colX + _kstr * 2.0, _rowY + _kstr, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + (_kw + _kstr) * 0.5, "Move");
_rowY += _kw + _kstr + _rowStep;

draw_sprite_ext(sprKeyboardShift, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Sprint");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardSpace, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Jump");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardR, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Reload");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprMouseRight, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Mouselook");
_rowY += _kw + _rowStep;

draw_sprite_ext(sprKeyboardP, 0, _colX, _rowY, _ks, _ks, 0.0, c_white, 1.0);
draw_text(_lblX, _rowY + _kw * 0.5, "Toggle Physics Debug");
_rowY += _kw + _rowStep;

// Draw gameplay status block.
var _accuracy = 0.0;
if (shotsFired > 0)
{
	_accuracy = (shotsHit / shotsFired) * 100.0;
}

draw_set_color(make_colour_rgb(210, 235, 255));
draw_text(_colX, _rowY + _kw * 0.5, "Ammo: " + string(ammoInMag) + " / " + string(ammoReserve));
_rowY += _kw + _rowStep;

draw_text(_colX, _rowY + _kw * 0.5, "Score: " + string(score));
_rowY += _kw + _rowStep;

draw_text(_colX, _rowY + _kw * 0.5, "Targets: " + string(targetsDestroyed));
_rowY += _kw + _rowStep;

draw_text(_colX, _rowY + _kw * 0.5, "Accuracy: " + string_format(_accuracy, 3, 1) + "%");
_rowY += _kw + _rowStep;

if (comboCount > 1 && comboTimer > 0.0)
{
	draw_set_color(make_colour_rgb(255, 210, 90));
	draw_text(_colX, _rowY + _kw * 0.5, "Combo x" + string(comboCount));
	_rowY += _kw + _rowStep;
}

if (isReloading)
{
	draw_set_color(make_colour_rgb(255, 170, 120));
	draw_text(_colX, _rowY + _kw * 0.5, "Reloading...");
	_rowY += _kw + _rowStep;
}

// Label active collectible crates in GUI space through the camera projection.
var _guiWidth = display_get_gui_width();
var _guiHeight = display_get_gui_height();
draw_set_halign(fa_center);
draw_set_valign(fa_bottom);
draw_set_color(make_colour_rgb(110, 215, 255));
for (var _ammoIdx = 0; _ammoIdx < array_length(ammoSlots); ++_ammoIdx)
{
	var _slot = ammoSlots[_ammoIdx];
	if (!_slot.isActive || _slot.node == undefined)
	{
		continue;
	}

	var _cratePosition = _slot.node.getWorldPosition();
	var _labelPosition = new GM3D_Vec3(_cratePosition.x, _cratePosition.y + 1.15, _cratePosition.z);
	var _screenPosition = camComponent.worldToScreen(_labelPosition);
	if (_screenPosition == undefined)
	{
		continue;
	}

	draw_text(_screenPosition.x * _guiWidth, _screenPosition.y * _guiHeight, "Ammo");
}

// Draw a minimal crosshair.
var _cx = _guiWidth * 0.5;
var _cy = _guiHeight * 0.5;
var _spread = 6.0 + weaponRecoil * 8.0;

draw_set_color(make_colour_rgb(240, 245, 255));
draw_line_width(_cx - _spread - 6.0, _cy, _cx - _spread, _cy, 2.0);
draw_line_width(_cx + _spread, _cy, _cx + _spread + 6.0, _cy, 2.0);
draw_line_width(_cx, _cy - _spread - 6.0, _cx, _cy - _spread, 2.0);
draw_line_width(_cx, _cy + _spread, _cx, _cy + _spread + 6.0, 2.0);

// Restore draw settings.
draw_set_color(_colorPrev);
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_font(_fontPrev);
