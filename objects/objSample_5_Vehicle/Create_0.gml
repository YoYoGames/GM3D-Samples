////////////////////////////////////////////////////////////////////////////////
//
// Vehicle showcase sample using GM3D vehicle physics components.
//
////////////////////////////////////////////////////////////////////////////////
event_inherited();

sampleTitle = "Vehicle Showcase";
sampleDesc = "Wheeled vehicle controller test loop";

// Load vehicle and prop assets used by the test loop.
assetCar = loadScene("kenney_car-kit/race.glb");
assetCone = loadScene("kenney_car-kit/cone.glb");

// Create sample camera and increase far clip for long straightaways.
var _camera = createCamera(scene, "vehicleCamera");
camNode = _camera.node;
camComponent = _camera.component;
camComponent.setFar(500.0);

// Set up directional sunlight and cool fog for depth perception.
createDirLight(scene, "vehicleSun", new GM3D_Vec3(0.35, 0.8, 0.4), c_white);

var _env = createEnvVolume(
	scene,
	"vehicleEnv",
	new GM3D_Vec3(50000.0),
	make_colour_rgb(70, 78, 92)
);
_env.component.setFogEnabled(true);
_env.component.setFogColor(make_colour_rgb(92, 104, 122));
_env.component.setFogStart(25.0);
_env.component.setFogEnd(140.0);

// Initialize the physics world used by vehicle simulation.
physicsWorld = new GM3D_PhysicsWorld(scene, {
	maxBodies : 512,
	fixedTimeStep : 1.0 / 60.0,
	maxSubSteps : 4,
});
physicsWorld.setGravity(new GM3D_Vec3(0.0, -9.81, 0.0));
physicsDebugDraw = false;
physicsWorld.setDebugDrawEnabled(false);

// Spawn traffic cones as collision references and slalom targets.
sampleSpawnConeLoopWithPhysics(scene, assetCone, 0.0, 0.0);

// Create a hidden ground collider. Visual road is not required for handling tests.
groundNode = scene.createNode("vehicleGround");
groundNode.setLocalPosition(new GM3D_Vec3(0.0, -0.2, 0.0));
groundBody = new GM3D_PhysicsBodyComponent();
groundBody.setMotionType(GM3D_EPhysicsMotionType.Static);
groundBody.setLayer(GM3D_EPhysicsLayer.Static);
groundShape = new GM3D_PhysicsShapeComponent();
groundShape.setShapeType(GM3D_EPhysicsShapeType.Box);
groundShape.setHalfExtents(new GM3D_Vec3(96.0, 0.2, 160.0));
groundShape.setFriction(1.1);
groundNode.addComponent(groundBody);
groundNode.addComponent(groundShape);

// Create a rig root so the visual hierarchy can differ from the physics body node.
carRigNode = scene.createNode("vehicleCarRig");
carRigNode.setLocalPosition(new GM3D_Vec3(0.0, 1.0, 81.0));

carVisualRoot = undefined;
if (assetCar != undefined)
{
	carVisualRoot = assetCar.spawnInto(scene, carRigNode);
}

// Resolve the node that contains the chassis mesh used for body collider setup.
var _nodeSearchRoot = carVisualRoot ?? carRigNode;
carNode = _nodeSearchRoot;
var _bodyNode = _nodeSearchRoot.findNodeByName("body");
if (_bodyNode != undefined)
{
	carNode = _bodyNode;
}

carBody = new GM3D_PhysicsBodyComponent();
carBody.setMotionType(GM3D_EPhysicsMotionType.Dynamic);
carBody.setLayer(GM3D_EPhysicsLayer.Default);
carBody.setMass(1325.0);
carBody.setLinearDamping(0.08);
carBody.setAngularDamping(1.05);
carNode.addComponent(carBody);

carShape = new GM3D_PhysicsShapeComponent();
carShape.setShapeType(GM3D_EPhysicsShapeType.ConvexHull);
// Build the chassis collider from the body mesh hierarchy.
carShape.setFriction(0.22);
carNode.addComponent(carShape);

// Resolve wheel nodes by name or synthesize fallbacks when missing.
wheelNodes = [];
wheelComps = [];

var _wheelNodeNames = [
	"wheel-front-left",
	"wheel-front-right",
	"wheel-back-left",
	"wheel-back-right",
];

var _fallbackOffsets = [
	new GM3D_Vec3(-0.90, -0.42, 1.40),
	new GM3D_Vec3(0.90, -0.42, 1.40),
	new GM3D_Vec3(-0.90, -0.42, -1.40),
	new GM3D_Vec3(0.90, -0.42, -1.40),
];

var _wheelEntries = [];
for (var _w = 0; _w < array_length(_wheelNodeNames); ++_w)
{
	var _wheelNode = _nodeSearchRoot.findNodeByName(_wheelNodeNames[_w]);
	if (_wheelNode == undefined)
	{
		_wheelNode = scene.createNode("wheel" + string(_w));
		carNode.addChild(_wheelNode);
		_wheelNode.setLocalPosition(_fallbackOffsets[_w]);

		if (assetCone != undefined)
		{
			var _wheelVisual = assetCone.spawnInto(scene, _wheelNode);
			if (_wheelVisual != undefined)
			{
				_wheelVisual.setLocalScale(new GM3D_Vec3(0.28));
			}
		}
	}

	array_push(_wheelEntries, {
		node : _wheelNode,
		dims : sampleGetWheelDimensionsFromMesh(_wheelNode)
	});
}

// Determine left/right wheel ordering in world space for stable indexing.
var _carWorldPos = carNode.getWorldPosition();
var _carWorldRight = carNode.getWorldRight();

for (var _entryIndex = 0; _entryIndex < array_length(_wheelEntries); ++_entryIndex)
{
	var _entryNode = _wheelEntries[_entryIndex].node;
	var _entryWorldPos = _entryNode.getWorldPosition();
	var _delta = new GM3D_Vec3(
		_entryWorldPos.x - _carWorldPos.x,
		_entryWorldPos.y - _carWorldPos.y,
		_entryWorldPos.z - _carWorldPos.z
	);
	_wheelEntries[_entryIndex].sideDot = _delta.dot(_carWorldRight);
}

var _frontLeft = 0;
var _frontRight = 1;
if (_wheelEntries[_frontLeft].sideDot > _wheelEntries[_frontRight].sideDot)
{
	_frontLeft = 1;
	_frontRight = 0;
}

var _rearLeft = 2;
var _rearRight = 3;
if (_wheelEntries[_rearLeft].sideDot > _wheelEntries[_rearRight].sideDot)
{
	_rearLeft = 3;
	_rearRight = 2;
}

// Create and configure wheel physics components in FL/FR/RL/RR order.
var _orderedWheelIndices = [_frontLeft, _frontRight, _rearLeft, _rearRight];
for (var _orderIndex = 0; _orderIndex < array_length(_orderedWheelIndices); ++_orderIndex)
{
	var _entry = _wheelEntries[_orderedWheelIndices[_orderIndex]];
	var _wheel = new GM3D_PhysicsVehicleWheelComponent();
	_wheel.setRadius(_entry.dims.radius);
	_wheel.setWidth(_entry.dims.width);
	if (_orderIndex <= 1)
	{
		_wheel.setMaxSteerAngle(0.50);
	}
	else
	{
		_wheel.setMaxSteerAngle(0.0);
	}
	if (_orderIndex == 0 || _orderIndex == 2)
	{
		_wheel.setTrackSide(GM3D_EPhysicsTrackSide.Left);
	}
	else
	{
		_wheel.setTrackSide(GM3D_EPhysicsTrackSide.Right);
	}
	_entry.node.addComponent(_wheel);

	array_push(wheelNodes, _entry.node);
	array_push(wheelComps, _wheel);
}

// Configure engine and transmission response.
carPowertrain = new GM3D_PhysicsVehiclePowertrainComponent();
carPowertrain.setMaxTorque(500.0);
carPowertrain.setMinRPM(1000.0);
carPowertrain.setMaxRPM(10000.0);
carPowertrain.setShiftUpRPM(8500.0);
carPowertrain.setShiftDownRPM(3500.0);
carPowertrain.setFinalDriveRatio(3.2);
carPowertrain.setGearCount(6);
carPowertrain.setGearRatio(0, 3.5);
carPowertrain.setGearRatio(1, 2.4);
carPowertrain.setGearRatio(2, 1.75);
carPowertrain.setGearRatio(3, 1.3);
carPowertrain.setGearRatio(4, 1.0);
carPowertrain.setGearRatio(5, 0.8);
carPowertrain.setReverseGearRatio(-3.2);
carPowertrain.setClutchStrength(10.0);
carPowertrain.setAutomaticTransmission(true);
carNode.addComponent(carPowertrain);

// Configure front and rear differentials.
carDiffFront = new GM3D_PhysicsVehicleDifferentialComponent();
carDiffFront.setLeftWheelIndex(0);
carDiffFront.setRightWheelIndex(1);
carNode.addComponent(carDiffFront);

carDiffRear = new GM3D_PhysicsVehicleDifferentialComponent();
carDiffRear.setLeftWheelIndex(2);
carDiffRear.setRightWheelIndex(3);
carNode.addComponent(carDiffRear);

// Configure anti-roll bars for front and rear axles.
carAntiRollFront = new GM3D_PhysicsVehicleAntiRollBarComponent();
carAntiRollFront.setLeftWheelIndex(0);
carAntiRollFront.setRightWheelIndex(1);
carAntiRollFront.setStiffness(12000.0);
carNode.addComponent(carAntiRollFront);

carAntiRollRear = new GM3D_PhysicsVehicleAntiRollBarComponent();
carAntiRollRear.setLeftWheelIndex(2);
carAntiRollRear.setRightWheelIndex(3);
carAntiRollRear.setStiffness(10000.0);
carNode.addComponent(carAntiRollRear);

// Assemble vehicle component and register all subsystems.
carVehicle = new GM3D_PhysicsVehicleComponent();
carNode.addComponent(carVehicle);

for (var _wheelIdx = 0; _wheelIdx < array_length(wheelComps); ++_wheelIdx)
{
	carVehicle.addWheel(wheelComps[_wheelIdx]);
}
carVehicle.setControllerType(GM3D_EPhysicsVehicleControllerType.Wheeled);
carVehicle.setPowertrain(carPowertrain);
carVehicle.addDifferential(carDiffFront);
carVehicle.addDifferential(carDiffRear);
carVehicle.addAntiRollBar(carAntiRollFront);
carVehicle.addAntiRollBar(carAntiRollRear);

// Resolve transforms, sync physics, then register vehicle with the world.
scene.update(0.0);
physicsWorld.syncScene();
physicsWorld.addVehicle(carVehicle);
physicsWorld.setVehicleTransmissionMode(carVehicle, true);
physicsWorld.setVehicleTargetGear(carVehicle, 1);

// Initialize player input state.
carThrottle = 0.0;
carSteering = 0.0;
carBrake = 0.0;
carHandBrake = 0.0;

// Configure follow camera defaults and interactive zoom limits.
camPitchFollow = 14.0;
camFollowTurnSpeed = 8.0;
camDistance = 10.5;
camDistanceTarget = camDistance;
camDistanceMin = 6.0;
camDistanceMax = 18.0;
camZoomStep = 0.9;
camZoomSmooth = 14.0;
camHeight = 2.2;
camSmooth = 10.0;
camLookSense = 0.2;
camPosition = new GM3D_Vec3(0.0, 4.0, 30.0);

// Start camera behind the car with the configured follow pitch.
var _initForward = carNode.getWorldForward();
var _initPlanar = new GM3D_Vec3(_initForward.x, 0.0, _initForward.z);
if (_initPlanar.lengthSq() <= 0.000001)
{
	_initPlanar.set(0.0, 0.0, -1.0);
}
else
{
	_initPlanar.normalize();
}

var _followPitchRadians = degtorad(camPitchFollow);
var _initialCameraForward = new GM3D_Vec3(
	-_initPlanar.x * cos(_followPitchRadians),
	sin(_followPitchRadians),
	-_initPlanar.z * cos(_followPitchRadians)
);
camNode.setLocalPosition(camPosition);
camNode.setLocalRotation(GM3D_Quaternion.fromLookRotation(_initialCameraForward));
