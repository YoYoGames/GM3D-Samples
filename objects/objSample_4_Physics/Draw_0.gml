// Render the sample scene.
event_inherited();

// Restore simulation poses after presenting the interpolated frame.
if (physicsWorld != undefined)
{
	physicsWorld.restoreSimulationPositions();
}
