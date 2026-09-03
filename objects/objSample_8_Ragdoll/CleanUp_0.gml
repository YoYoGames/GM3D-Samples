// Tear down the sample physics world and live crates.
crates = [];

physicsWorld.destroy();
physicsWorld = undefined;

// Delegate cleanup to the parent sample object.
event_inherited();
