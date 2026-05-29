////////////////////////////////////////////////////////////////////////////////
//
// UI constructors and helper functions.
//
////////////////////////////////////////////////////////////////////////////////

/// @func CButtonBase(_onClick)
///
/// @desc Shared UI button logic.
///
/// @param {Function} _onClick A function executed when the button is
/// clicked.
function CButtonBase(_onClick) constructor
{
	onClick = _onClick;
	x = 0.0;
	y = 0.0;
	width = 64.0;
	height = 64.0;
	scale = 1.0;
	hovered = false;
	wasHovered = false;
	pressed = false;

	static updateLayout = function ()
	{
	};

	static getHoverScale = function ()
	{
		return 1.08;
	};

	static drawSelf = function (_drawX, _drawY, _drawW, _drawH)
	{
	};

	static update = function ()
	{
		updateLayout();

		var _mouseXGui = device_mouse_x_to_gui(0);
		var _mouseYGui = device_mouse_y_to_gui(0);

		wasHovered = hovered;
		hovered = point_in_rectangle(_mouseXGui, _mouseYGui, x, y, x + width, y + height);

		if (hovered && !wasHovered)
		{
			audio_play_sound(sndHover, 0, false);
		}

		if (mouse_check_button_pressed(mb_left) && hovered)
		{
			pressed = true;
		}

		if (mouse_check_button_released(mb_left))
		{
			if (pressed && hovered)
			{
				audio_play_sound(sndClick, 0, false);
				onClick();
			}

			pressed = false;
		}

		if (!mouse_check_button(mb_left))
		{
			pressed = false;
		}

		var _hoverScale = getHoverScale();
		scale = lerp(scale, pressed ? 0.92 : (hovered ? _hoverScale : 1.0), 0.25);
	};

	static draw = function ()
	{
		var _drawW = width * scale;
		var _drawH = height * scale;
		var _drawX = x + (width - _drawW) * 0.5;
		var _drawY = y + (height - _drawH) * 0.5;

		drawSelf(_drawX, _drawY, _drawW, _drawH);
	};
}

/// @func CButton(_font, _text, _onClick)
///
/// @desc A text UI button.
///
/// @param {Asset.GMFont} _font The font used by the button.
/// @param {String} _text The button text.
/// @param {Function} _onClick A function executed when the button is
/// clicked.
function CButton(_font, _text, _onClick) : CButtonBase(_onClick) constructor
{
	font = _font;
	text = _text;

	static updateLayout = function ()
	{
		var _fontPrev = draw_get_font();
		draw_set_font(font);

		var _labelW = ceil(string_width(text));
		var _labelH = ceil(string_height(text));

		draw_set_font(_fontPrev);

		width = max(_labelW + 36.0, 64.0);
		height = max(_labelH + 24.0, 48.0);
		x = display_get_gui_width() - width - 32.0;
		y = display_get_gui_height() - height - 32.0;
	};

	static drawSelf = function (_drawX, _drawY, _drawW, _drawH)
	{
		draw_sprite_stretched_ext(
			sprButtonSquareDepthFlat,
			0,
			_drawX,
			_drawY,
			_drawW,
			_drawH,
			c_white,
			1.0
		);

		var _fontPrev = draw_get_font();
		var _halignPrev = draw_get_halign();
		var _valignPrev = draw_get_valign();

		draw_set_font(font);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);

		draw_text(_drawX + _drawW * 0.5, _drawY + _drawH * 0.5, text);

		draw_set_font(_fontPrev);
		draw_set_halign(_halignPrev);
		draw_set_valign(_valignPrev);
	};
}

/// @func CIconButton(_onClick, _iconIdx)
///
/// @desc An icon-only UI button.
///
/// @param {Function} _onClick A function executed when the button is
/// clicked.
/// @param {Asset.GMSprite} _iconIdx The icon sprite.
function CIconButton(_onClick, _iconIdx) : CButtonBase(_onClick) constructor
{
	iconIdx = _iconIdx;

	static getHoverScale = function ()
	{
		return 1.12;
	};

	static drawSelf = function (_drawX, _drawY, _drawW, _drawH)
	{
		var _w = sprite_get_width(iconIdx);
		var _h = sprite_get_height(iconIdx);
		var _iconFill = 0.5;
		var _sx = (_w > 0) ? (_drawW / _w) * _iconFill : 1.0;
		var _sy = (_h > 0) ? (_drawH / _h) * _iconFill : 1.0;
		var _ox = sprite_get_xoffset(iconIdx);
		var _oy = sprite_get_yoffset(iconIdx);

		draw_sprite_ext(
			iconIdx,
			0,
			_drawX + _drawW * 0.5 + (_ox - _w * 0.5) * _sx,
			_drawY + _drawH * 0.5 + (_oy - _h * 0.5) * _sy,
			_sx,
			_sy,
			0.0,
			c_white,
			1.0
		);
	};
}

/// @func createNavButton(_delta, _iconSprite)
///
/// @desc Creates an arrow navigation icon button.
///
/// @param {Real} _delta The sample index step applied when clicked.
/// @param {Asset.GMSprite} _iconSprite The arrow sprite asset.
/// @self objMain
function createNavButton(_delta, _iconSprite)
{
	var _onClick = method({ _delta }, function ()
	{
		var _d = _delta;
		with (objMain)
		{
			shiftSample(_d);
		}
	});

	return (new CIconButton(_onClick, _iconSprite));
}
