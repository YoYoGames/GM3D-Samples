////////////////////////////////////////////////////////////////////////////////
//
// Scene and asset helpers for sample objects.
//
////////////////////////////////////////////////////////////////////////////////

/// @func loadScene(_fileName)
///
/// @desc Loads a glTF scene from disk, assigns sample shaders, freezes the
/// scene source, and tracks it for cleanup.
///
/// @param {String} _fileName Relative path to the glTF file.
///
/// @return {Struct.GM3D_Scene|Undefined} Frozen loaded scene, or undefined
/// if loading failed.
///
/// @self objSample
function loadScene(_fileName)
{
	var _filePath = working_directory + _fileName;
	var _scene = GM3D_Scene.loadGltf(_filePath);
	if (_scene == undefined)
	{
		return undefined;
	}

	assignShaders(_scene);
	_scene.freeze();
	array_push(assets, _scene);
	return _scene;
}

/// @func assignShaders(_scene)
///
/// @desc Assigns shaders to all materials in a scene. Optionally uses
/// instanced shader variants.
///
/// @param {Struct.GM3D_Scene} _scene Scene to assign shaders to.
/// @param {Bool} [_instanced] Whether to use instanced shader variants.
/// Defaults to false.
///
/// @self objSample
function assignShaders(_scene, _instanced = false)
{
	var _shStatic = _instanced ? shStaticInstanced : shStatic;
	var _shAnimated = _instanced ? shAnimatedInstanced : shAnimated;
	var _shStaticShadow = _instanced ? shStaticInstancedShadow : shStaticShadow;
	var _shAnimatedShadow = _instanced ? shAnimatedInstancedShadow : shAnimatedShadow;
	var _shaderContext = { _shStatic, _shAnimated, _shStaticShadow, _shAnimatedShadow };

	_scene.forEachMaterial(method(_shaderContext, function(_material, _context)
	{
		var _shader = (_context.skinnedMeshCount > 0) ? _shAnimated : _shStatic;
		var _shadowShader = (_context.skinnedMeshCount > 0) ? _shAnimatedShadow : _shStaticShadow;
		_material.setShader(GM3D_ERenderPass.Forward, _shader);
		_material.setShader(GM3D_ERenderPass.Shadow, _shadowShader);
	}));
}
