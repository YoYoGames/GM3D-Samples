// Destroy the current sample
with (objSample)
{
	instance_destroy();
}

// Destroy UI fonts
font_delete(fontLarge);
font_delete(fontMedium);
font_delete(fontSmall);
