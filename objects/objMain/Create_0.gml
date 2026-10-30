////////////////////////////////////////////////////////////////////////////////
//
// Main object that handles switching between scenes and draws shared UI.
//
////////////////////////////////////////////////////////////////////////////////

// Seconds passed since the last frame
#macro DELTA_SECONDS (delta_time * 0.000001)

// Array of all existing samples
samples = [
	objSample_0_Static,
	objSample_1_Animated,
	objSample_2_Scene,
	objSample_3_Forest,
	objSample_4_Physics,
	objSample_5_Vehicle,
	objSample_6_FPS,
	objSample_7_Terrain,
	objSample_8_Ragdoll,
	objSample_9_Navigation,
];

// The current sample index
sampleIdx = 9;

// Load UI fonts
var _fontPath = working_directory + "Kenney Future.ttf";
fontLarge = -1;
fontMedium = -1;
fontSmall = -1;

if (file_exists(_fontPath))
{
	try
	{
		fontLarge = font_add(_fontPath, 30, false, false, 32, 126);
		fontMedium = font_add(_fontPath, 22, false, false, 32, 126);
		fontSmall = font_add(_fontPath, 18, false, false, 32, 126);
	}
	catch (_e)
	{
		// Font loading failed, will use default rendering
		fontLarge = -1;
		fontMedium = -1;
		fontSmall = -1;
	}
}

// Create buttons for switching between samples
btnLeft = createNavButton(-1, sprArrowBasicW);
btnRight = createNavButton(1, sprArrowBasicE);

// Go to the first sample
gotoSample(sampleIdx);
