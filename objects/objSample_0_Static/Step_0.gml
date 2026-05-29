// Advance orbit angle and apply the updated camera pose
orbitAngle += orbitSpeed * DELTA_SECONDS;
orbitCamera(camNode, orbitCenter, orbitRadius, orbitHeight, orbitAngle);

// Flush inherited scene updates after camera movement
event_inherited();
