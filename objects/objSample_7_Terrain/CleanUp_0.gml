// Tear down the sample physics world and all owned resources.
if (physicsWorld != undefined)
{
	physicsWorld.destroy();
	physicsWorld = undefined;
}

// Delegate shared cleanup to the parent sample object.
event_inherited();
