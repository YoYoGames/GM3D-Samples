////////////////////////////////////////////////////////////////////////////////
//
// This sample showcases a simple animated model.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

// Set sample info
sampleTitle = "Animated Model";
sampleDesc = "Single animated GLB + button to cycle animations";

// Load model and spawn it into the main scene
model = loadScene("kenney_mini-characters/character-female-b.glb");
var _root = model.spawnInto(scene, undefined);

// Get scene bounds for camera positioning
var _boundingSphere = scene.getBoundingSphere();
var _center = _boundingSphere.origin;
var _radius = _boundingSphere.radius;
var _focus = new GM3D_Vec3(
	_center.x,
	_center.y + 0.5,
	_center.z
);

// Create and position a camera node
var _camera = createCamera(scene, "sampleAnimatedCamera");
var _camNode = _camera.node;
var _camComp = _camera.component;

var _camDist = max(_radius * 1.0, 2.5);
var _camHeight = max(_radius * 0.5, 1.4) + 0.5;

var _camPos = new GM3D_Vec3(
	_focus.x,
 	_focus.y + _camHeight,
	_focus.z + _camDist
);
_camNode.setLocalPosition(_camPos);
var _look = (new GM3D_Vec3()).subVectors(_camPos, _focus);
_camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_look));

// Create a directional light
var _light = createDirLight(
	scene,
	"sampleAnimatedLight",
	new GM3D_Vec3(0.3, 0.9, 0.2),
	c_white
);
var _lightNode = _light.node;
var _lightComp = _light.component;

// Create an environment volume with fog
var _env = createEnvVolume(
	scene,
	"envVolumeAnimated",
	new GM3D_Vec3(20000.0),
	make_colour_rgb(80, 80, 100)
);
var _envNode = _env.node;

// Set up animations
animComp = _root.findAnimationComponent();
if (animComp != undefined)
{
	animComp.setEnabled(true);
}

animCount = 0;
animIndex = 0;
animTime = 0.0;
animName = "No animations";

animCount = model.animationCount;
if (animCount > 0)
{
	animIndex = findAnimIndex(model, "idle");

	var _anim = model.getAnimation(animIndex);
	if (_anim == undefined)
	{
		animName = "Animation " + string(animIndex + 1);
	}
	else
	{
		animName = string(_anim.path);
	}

	if (animComp != undefined)
	{
		animComp.setTime(0.0);
		animComp.setSpeed(1.0);
		animComp.play(animIndex, true);
	}
}

btnNext = new CButton(objMain.fontSmall, "Next Animation", function ()
{
	if (animCount <= 0)
	{
		return;
	}

	animIndex = (animIndex + 1) mod animCount;
	animTime = 0.0;

	if (model != undefined)
	{
		var _anim = model.getAnimation(animIndex);
		if (_anim == undefined)
		{
			animName = "Animation " + string(animIndex + 1);
		}
		else
		{
			animName = string(_anim.path);
		}

		if (animComp != undefined)
		{
			animComp.setTime(0.0);
			animComp.setSpeed(1.0);
			animComp.play(animIndex, true);
		}
	}

	audio_play_sound(sndClick, 0, false);
});

btnNext.updateLayout();
