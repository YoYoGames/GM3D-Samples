////////////////////////////////////////////////////////////////////////////////
//
// This sample showcases a scene composed of multiple models, and a mouselook
// camera.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

// Set sample info
sampleTitle = "Composed Scene";
sampleDesc = "Static + animated models + mouselook camera";

// Scene composition state
var _nodes = [];

// Camera state for mouselook and split screen
split = false;
camIdx = 0;

camPos = new GM3D_Vec3(0.0, 2.0, 7.0);
camYaw = 180.0;
camPitch = 20.0;
camSpeed = 4.0;
fast = 2.0;
sense = 0.20;

var _secYawOff = 35.0;
var _secDist = 2.5;
var _secHeight = 0.8;

// Create primary and secondary cameras for optional split screen
var _cam0 = createCamera(scene, "CameraPrimary");
var _cam1 = createCamera(scene, "CameraSecondary", [0.5, 0.0, 0.5, 1.0]);

camNode0 = _cam0.node;
camComp0 = _cam0.component;
camNode1 = _cam1.node;
camComp1 = _cam1.component;

camComp1.setEnabled(false);
camComp1.setAlpha(0.0);

// Create a directional light
var _light = createDirLight(
	scene,
	"DirectionalLight",
	new GM3D_Vec3(0.35, 0.8, 0.45),
	c_white
);
var _lightNode = _light.node;
var _lightComp = _light.component;

// Create environment volume with fog for atmospheric effect
var _env = createEnvVolume(
	scene,
	"EnvironmentVolume",
	new GM3D_Vec3(20000.0, 20000.0, 20000.0),
	make_colour_rgb(80, 80, 100)
);
var _envNode = _env.node;
_env.component.setFogEnabled(true);
_env.component.setFogColor(c_silver);
_env.component.setFogStart(5.0);
_env.component.setFogEnd(13.0);

// Load and spawn platform
var platform = loadScene("kenney_platformer-kit/platform.glb");

{
	var _root = platform.spawnInto(scene, undefined);
	_root.setLocalPosition(new GM3D_Vec3(0.0, -0.4, 0.0));
	_root.setLocalScale(new GM3D_Vec3(2.4, 2.4, 2.4));

	var _rotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(0.0));
	_root.setLocalRotation(_rotation.normalizeSafe(0.000001));
	array_push(_nodes, _root);
}

// Load and spawn broad-leaved tree
var tree = loadScene("kenney_platformer-kit/tree.glb");

{
	var _root = tree.spawnInto(scene, undefined);
	_root.setLocalPosition(new GM3D_Vec3(-3.2, 0.0, -3.6));
	_root.setLocalScale(new GM3D_Vec3(1.2, 1.2, 1.2));

	var _rotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(0.0));
	_root.setLocalRotation(_rotation.normalizeSafe(0.000001));
	array_push(_nodes, _root);
}

var treePine = loadScene("kenney_platformer-kit/tree-pine.glb");

{
	var _root = treePine.spawnInto(scene, undefined);
	_root.setLocalPosition(new GM3D_Vec3(3.4, 0.0, -3.2));
	_root.setLocalScale(new GM3D_Vec3(1.1, 1.1, 1.1));

	var _rotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(0.0));
	_root.setLocalRotation(_rotation.normalizeSafe(0.000001));
	array_push(_nodes, _root);
}

var flowers = loadScene("kenney_platformer-kit/flowers.glb");

{
	var _root = flowers.spawnInto(scene, undefined);
	_root.setLocalPosition(new GM3D_Vec3(-1.6, 0.0, -1.8));
	_root.setLocalScale(new GM3D_Vec3(1.0, 1.0, 1.0));

	var _rotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(0.0));
	_root.setLocalRotation(_rotation.normalizeSafe(0.000001));
	array_push(_nodes, _root);
}

var grass = loadScene("kenney_platformer-kit/grass.glb");

{
	var _root = grass.spawnInto(scene, undefined);
	_root.setLocalPosition(new GM3D_Vec3(1.8, 0.0, -1.6));
	_root.setLocalScale(new GM3D_Vec3(1.0, 1.0, 1.0));

	var _rotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(0.0));
	_root.setLocalRotation(_rotation.normalizeSafe(0.000001));
	array_push(_nodes, _root);
}

var rocks = loadScene("kenney_platformer-kit/rocks.glb");

{
	var _root = rocks.spawnInto(scene, undefined);
	_root.setLocalPosition(new GM3D_Vec3(0.0, 0.0, -2.8));
	_root.setLocalScale(new GM3D_Vec3(1.1, 1.1, 1.1));

	var _rotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(20.0));
	_root.setLocalRotation(_rotation.normalizeSafe(0.000001));
	array_push(_nodes, _root);
}

var _charRoot = undefined;
var character = loadScene("kenney_mini-characters/character-female-b.glb");

{
	var _root = character.spawnInto(scene, undefined);
	_root.setLocalPosition(new GM3D_Vec3(-0.9, 0.0, 0.0));
	_root.setLocalScale(new GM3D_Vec3(1.0, 1.0, 1.0));

	var _rotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(20.0));
	_root.setLocalRotation(_rotation.normalizeSafe(0.000001));

	if (character.animationCount > 0)
	{
		var _anim = findAnimComponent(_root);
		if (_anim != undefined)
		{
			var _animIndex = findAnimIndex(character, "idle");
			_anim.setEnabled(true);
			_anim.setTime(0.0);
			_anim.setSpeed(1.0);
			_anim.play(_animIndex, true);
		}
	}

	array_push(_nodes, _root);
	_charRoot = _root;
}

var _foxRoot = undefined;
var fox = loadScene("kenney_cube-pets_1.0/animal-fox.glb");

{
	var _root = fox.spawnInto(scene, undefined);
	_root.setLocalPosition(new GM3D_Vec3(0.95, 0.0, 0.55));
	_root.setLocalScale(new GM3D_Vec3(0.3, 0.3, 0.3));

	var _rotation = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.up(), degtorad(-25.0));
	_root.setLocalRotation(_rotation.normalizeSafe(0.000001));

	if (fox.animationCount > 0)
	{
		var _anim = findAnimComponent(_root);
		if (_anim != undefined)
		{
			var _animIndex = findAnimIndex(fox, "idle");
			_anim.setEnabled(true);
			_anim.setTime(0.0);
			_anim.setSpeed(1.0);
			_anim.play(_animIndex, true);
		}
	}

	array_push(_nodes, _root);
	_foxRoot = _root;
}

var _bounds = getBounds(scene);
var _focus = _bounds.center;

camPos = new GM3D_Vec3(
	_focus.x,
	_focus.y + max(_bounds.radius * 0.8, 1.6),
	_focus.z + max(_bounds.radius * 2.6, 6.0)
);

camSpeed = max(_bounds.radius * 1.6, 4.0);
_secDist = max(_bounds.radius * 0.7, 2.5);
_secHeight = max(_bounds.radius * 0.2, 0.8);

secPos = camPos.clone();
secYaw = camYaw;
secPitch = camPitch;

btnSplit = new CButton(objMain.fontSmall, "split", function ()
{
	split = !split;

	if (split)
	{
		secPos = camPos.clone();
		secYaw = camYaw;
		secPitch = camPitch;
	}
	else if (camIdx == 1)
	{
		camPos = secPos.clone();
		camYaw = secYaw;
		camPitch = secPitch;
	}

	if (split)
	{
		camComp0.setEnabled(true);
		camComp0.setScreenRect([0.0, 0.0, 0.5, 1.0]);
		camComp0.setOrder(0);
		camComp0.setAlpha(1.0);

		camComp1.setEnabled(true);
		camComp1.setScreenRect([0.5, 0.0, 0.5, 1.0]);
		camComp1.setOrder(1);
		camComp1.setAlpha(1.0);
	}
	else
	{
		camIdx = 0;

		camComp0.setEnabled(true);
		camComp0.setScreenRect([0.0, 0.0, 1.0, 1.0]);
		camComp0.setOrder(0);
		camComp0.setAlpha(1.0);

		camComp1.setEnabled(false);
		camComp1.setScreenRect([0.0, 0.0, 0.0, 0.0]);
		camComp1.setOrder(1);
		camComp1.setAlpha(0.0);
	}

	audio_play_sound(sndClick, 0, false);
});

btnSplit.updateLayout();

if (split)
{
	camComp0.setEnabled(true);
	camComp0.setScreenRect([0.0, 0.0, 0.5, 1.0]);
	camComp0.setOrder(0);
	camComp0.setAlpha(1.0);

	camComp1.setEnabled(true);
	camComp1.setScreenRect([0.5, 0.0, 0.5, 1.0]);
	camComp1.setOrder(1);
	camComp1.setAlpha(1.0);
}
else
{
	camIdx = 0;

	camComp0.setEnabled(true);
	camComp0.setScreenRect([0.0, 0.0, 1.0, 1.0]);
	camComp0.setOrder(0);
	camComp0.setAlpha(1.0);

	camComp1.setEnabled(false);
	camComp1.setScreenRect([0.0, 0.0, 0.0, 0.0]);
	camComp1.setOrder(1);
	camComp1.setAlpha(0.0);
}

var _forward0 = getForwardVec(camYaw, camPitch);
camNode0.setLocalPosition(camPos);
alignNode(camNode0, _forward0);

var _forward1 = getForwardVec(secYaw, secPitch);
camNode1.setLocalPosition(secPos);
alignNode(camNode1, _forward1);
