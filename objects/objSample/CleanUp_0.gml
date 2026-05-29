// Destroy the runtime scene instance
scene.destroy();
scene = undefined;

// Destroy all loaded source scenes
for (var i = 0; i < array_length(assets); ++i)
{
	assets[i].destroy();
}
assets = [];

// Release renderer ownership
renderer = undefined;
