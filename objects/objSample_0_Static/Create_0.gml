////////////////////////////////////////////////////////////////////////////////
//
// This sample showcases a simple static model with orbit camera.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

// Set sample info
sampleTitle = "Static Model";
sampleDesc = "Single static GLB + directional light + orbit camera";

// Load model and spawn it into the main scene
var _model = loadScene("kenney_platformer-kit/tree.glb");
var _root = _model.spawnInto(scene, undefined);

// Create a node with a camera component
var _camera = createCamera(scene, "sampleStaticCamera");
camNode = _camera.node;
var _camComp = _camera.component;

// Create a node with a direcitonal light component
var _light = createDirLight(
	scene,
	"sampleStaticLight",
	new GM3D_Vec3(0.45, 0.8, 0.35),
	c_white
);
var _lightNode = _light.node;
var _lightComp = _light.component;

// Create a node with an environment volue component. This is used to drive
// fog and ambient light settings
var _env = createEnvVolume(
	scene,
	"envVolumeStatic",
	new GM3D_Vec3(20000.0),
	make_colour_rgb(80, 80, 100)
);
var _envNode = _env.node;

// Get scene bounds and apply camera position
var _boundingSphere = scene.getBoundingSphere();

orbitCenter = _boundingSphere.origin;
orbitRadius = max(_boundingSphere.radius * 2.2, 3.0);
orbitHeight = max(_boundingSphere.radius * 0.7, 1.2);
orbitAngle = 40.0;
orbitSpeed = 18.0;

orbitCamera(camNode, orbitCenter, orbitRadius, orbitHeight, orbitAngle);
