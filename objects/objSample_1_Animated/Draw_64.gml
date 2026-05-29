// Save draw settings
var _colorPrev = draw_get_color();
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();
var _fontPrev = draw_get_font();

// Configure text rendering for the animation label
draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);

// Draw active animation name
draw_set_font(global.ui.fontMedium);
draw_text(20, 120, "Animation: " + animName);

// Draw interactive UI controls
draw_set_font(global.ui.fontSmall);

nextBtn.draw();

// Restore draw settings
draw_set_color(_colorPrev);
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_font(_fontPrev);
