// Save draw settings
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();
var _fontPrev = draw_get_font();

// Configure label rendering
draw_set_font(objMain.fontSmall);

draw_set_halign(fa_left);
draw_set_valign(fa_top);

// Draw animation state and control button
draw_text(20, 120, "Animation: " + animName);

btnNext.draw();

// Restore draw settings
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);
draw_set_font(_fontPrev);
