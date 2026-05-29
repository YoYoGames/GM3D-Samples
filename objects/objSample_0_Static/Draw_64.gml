// Save incoming GUI alignment state
var _halignPrev = draw_get_halign();
var _valignPrev = draw_get_valign();

// Configure alignment for any sample overlay content
draw_set_halign(fa_left);
draw_set_valign(fa_top);

// Restore GUI alignment state for downstream draw events
draw_set_halign(_halignPrev);
draw_set_valign(_valignPrev);

