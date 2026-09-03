// Handle ragdoll controls.
if (ragdollAdded)
{
	if (keyboard_check_pressed(ord("R")))
	{
		physicsWorld.setRagdollState(characterNode, GM3D_ERagdollState.Simulating);
	}

	if (keyboard_check_pressed(ord("Q")))
	{
		// Simulate the left arm only.
		physicsWorld.setRagdollState(characterNode, GM3D_ERagdollState.Simulating, 0.0, [3]);
	}

	if (keyboard_check_pressed(ord("E"))
		&& physicsWorld.getRagdollState(characterNode) == GM3D_ERagdollState.Simulating)
	{
		physicsWorld.setRagdollState(
			characterNode,
			GM3D_ERagdollState.BlendingToAnimation,
			0.4,
			undefined,
			GM3D_ERagdollRecoveryMode.EntryTransform
		);
	}
}

if (keyboard_check_pressed(ord("S")))
{
	physicsDebugDraw = !physicsDebugDraw;
	physicsWorld.setDebugDrawEnabled(physicsDebugDraw);
}

// Launch crates while P is held.
if (keyboard_check(ord("P")) && launchCooldown <= 0.0)
{
	_launchCrate();
	launchCooldown = 0.08;
}
launchCooldown = max(0.0, launchCooldown - DELTA_SECONDS);

// Despawn expired crates.
for (var _crateIdx = array_length(crates) - 1; _crateIdx >= 0; --_crateIdx)
{
	var _crate = crates[_crateIdx];
	_crate.ttl -= DELTA_SECONDS;

	if (_crate.ttl <= 0.0)
	{
		_despawnCrate(_crateIdx);
	}
	else
	{
		crates[_crateIdx] = _crate;
	}
}

// Update the camera and physics.
camOrbitAngle += camOrbitSpeedDegPerSec * DELTA_SECONDS;
orbitCamera(camNode, camOrbitCenter, camOrbitRadius, camOrbitHeight, camOrbitAngle);

scene.update(DELTA_SECONDS);
physicsWorld.step(DELTA_SECONDS);
physicsWorld.interpolateForRender();

// Cache the state shown by the controls overlay.
ragdollStateDisplay = ragdollAdded ? physicsWorld.getRagdollState(characterNode) : GM3D_ERagdollState.Animated;
