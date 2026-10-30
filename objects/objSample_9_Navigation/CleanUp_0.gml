// Tear down navigation resources and restore scene edit mode.
if (navigationComponent != undefined)
{
	if (agentNode != undefined)
	{
		agentNode.removeComponent(navigationComponent);
	}
	navigationComponent = undefined;
}

for (var _wandererIdx = 0; _wandererIdx < array_length(navigationWanderers); ++_wandererIdx)
{
	var _wanderer = navigationWanderers[_wandererIdx];
	if (_wanderer.component != undefined && _wanderer.node != undefined)
	{
		_wanderer.node.removeComponent(_wanderer.component);
	}
}
navigationWanderers = [];

if (navigationWorld != undefined)
{
	navigationWorld.destroy();
	navigationWorld = undefined;
}

if (navMesh != undefined)
{
	navMesh.destroy();
	navMesh = undefined;
}

if (physicsWorld != undefined)
{
	physicsWorld.destroy();
	physicsWorld = undefined;
}

// Static nodes may be edited again while the parent scene is being torn down.
if (scene != undefined)
{
	scene.setEditMode(GM3D_ESceneEditMode.Node);
}

// Delegate shared cleanup to the parent sample object.
event_inherited();
