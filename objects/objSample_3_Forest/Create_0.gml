////////////////////////////////////////////////////////////////////////////////
//
// This sample showcases rendering of tens of thousands of models via GPU
// instancing.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

// Set sample info
sampleTitle = "Instanced Forest";
sampleDesc = "Thousands of models drawn with GPU instancing";

// Free-look camera state
camPos = new GM3D_Vec3(0.0, 5.0, 150.0);
camSpeed = 25.0;
fast = 4.0;
sense = 0.20;

// Create a camera node
var _camera = createCamera(scene, "forestCamera");
camNode = _camera.node;
camComponent = _camera.component;

// Create a directional light
var _light = createDirLight(
	scene,
	"forestLight",
	new GM3D_Vec3(0.3, 0.85, 0.35),
	c_white
);

// Create environment volume with fog
var _env = createEnvVolume(
	scene,
	"forestEnv",
	new GM3D_Vec3(40000.0),
	make_colour_rgb(30, 50, 35)
);
_env.component.setFogEnabled(true);
_env.component.setFogColor(make_colour_rgb(55, 85, 55));
_env.component.setFogStart(22.0);
_env.component.setFogEnd(95.0);

// Load and configure tree variants for instanced rendering
var _tree = loadScene("kenney_platformer-kit/tree.glb");
var _treePine = loadScene("kenney_platformer-kit/tree-pine.glb");

assignShaders(_tree, true);
assignShaders(_treePine, true);

// Load and configure fox for instanced animated rendering
var _fox = loadScene("kenney_cube-pets_1.0/animal-fox.glb");

assignShaders(_fox, true);

var _animIndex = findAnimIndex(_fox, "idle");

// Scatter thousands of trees and animated foxes across the landscape
random_set_seed(12345);

treeCount = 20000;
foxCount = 2000;

var _halfSpread = 150.0;

// Spawn trees
for (var _i = 0; _i < treeCount; ++_i)
{
	var _src = ((_i mod 3) == 0) ? _treePine : _tree;
	if (_src == undefined)
	{
		continue;
	}

	var _tx = random_range(-_halfSpread, _halfSpread);
	var _tz = random_range(-_halfSpread, _halfSpread);
	var _scale = random_range(0.70, 1.25);
	var _yaw = random(360.0);

	var _root = _src.spawnInto(scene, undefined);
	if (_root == undefined)
	{
		continue;
	}

	_root.setLocalPosition(new GM3D_Vec3(_tx, 0.0, _tz));
	_root.setLocalScale(new GM3D_Vec3(_scale));

	var _rot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_yaw));
	_root.setLocalRotation(_rot.normalizeSafe(0.000001));
}

// Spawn animated foxes
for (var _i = 0; _i < foxCount; ++_i)
{
	if (_fox == undefined)
	{
		break;
	}

	var _tx = random_range(-_halfSpread, _halfSpread);
	var _tz = random_range(-_halfSpread, _halfSpread);
	var _scale = random_range(0.25, 0.35);
	var _yaw = random(360.0);

	var _root = _fox.spawnInto(scene, undefined);
	if (_root == undefined)
	{
		continue;
	}

	_root.setLocalPosition(new GM3D_Vec3(_tx, 0.0, _tz));
	_root.setLocalScale(new GM3D_Vec3(_scale));

	var _rot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(_yaw));
	_root.setLocalRotation(_rot.normalizeSafe(0.000001));

	var _anim = _root.findAnimationComponent();
	if (_anim != undefined)
	{
		_anim.setEnabled(true);
		_anim.setSpeed(random_range(0.85, 1.15));
		_anim.setTime(random(10.0));
		_anim.play(_animIndex, true);
	}
}

var _initialForward = new GM3D_Vec3(0.0, sin(degtorad(8.0)), cos(degtorad(8.0)));
camNode.setLocalPosition(camPos);
camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_initialForward));
