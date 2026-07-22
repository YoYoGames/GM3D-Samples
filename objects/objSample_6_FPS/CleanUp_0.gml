// Tear down the sample physics world and all owned resources.
window_mouse_set_locked(false);

if (physicsWorld != undefined)
{
	physicsWorld.destroy();
	physicsWorld = undefined;
}

// Delegate shared cleanup to the parent sample object.
event_inherited();
