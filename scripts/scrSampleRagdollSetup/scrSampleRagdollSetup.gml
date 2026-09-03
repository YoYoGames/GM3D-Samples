////////////////////////////////////////////////////////////////////////////////
//
// Ragdoll authoring helpers for sample objects.
//
////////////////////////////////////////////////////////////////////////////////

/// @func makeRagdollBone(_name, _parentBoneIndex, _radius, _halfHeight, _localOffset, _mass)
///
/// @desc Builds a capsule-shaped ragdoll bone.
///
/// @param {String} _name Bone name.
/// @param {Real} _parentBoneIndex Parent bone index, or -1 for the root.
/// @param {Real} _radius Capsule radius.
/// @param {Real} _halfHeight Capsule half-height.
/// @param {Struct.GM3D_Vec3} _localOffset Local shape offset.
/// @param {Real} _mass Bone mass.
///
/// @return {Struct.GM3D_RagdollBone} Configured bone.
function makeRagdollBone(
	_name,
	_parentBoneIndex,
	_radius,
	_halfHeight,
	_localOffset,
	_mass
)
{
	var _bone = new GM3D_RagdollBone();
	_bone.setName(_name);
	_bone.setParentBoneIndex(_parentBoneIndex);
	_bone.setShapeType(GM3D_EPhysicsShapeType.Capsule);
	_bone.setHalfExtents(new GM3D_Vec3(_radius, _halfHeight, _radius));
	_bone.setLocalOffset(_localOffset);
	_bone.setMass(_mass);
	return _bone;
}

/// @func makeSidewaysRagdollBone(_name, _parentBoneIndex, _radius, _halfHeight, _localOffset, _mass)
///
/// @desc Builds a capsule-shaped ragdoll bone aligned to the X axis.
///
/// @param {String} _name Bone name.
/// @param {Real} _parentBoneIndex Parent bone index, or -1 for the root.
/// @param {Real} _radius Capsule radius.
/// @param {Real} _halfHeight Capsule half-height.
/// @param {Struct.GM3D_Vec3} _localOffset Local shape offset.
/// @param {Real} _mass Bone mass.
///
/// @return {Struct.GM3D_RagdollBone} Configured bone.
function makeSidewaysRagdollBone(
	_name,
	_parentBoneIndex,
	_radius,
	_halfHeight,
	_localOffset,
	_mass
)
{
	var _bone = makeRagdollBone(_name, _parentBoneIndex, _radius, _halfHeight, _localOffset, _mass);
	var _rot = GM3D_Quaternion.fromAxisAngle(GM3D_Vec3.forward(), degtorad(90.0));
	_bone.setLocalRotation(_rot.normalizeSafe(0.000001));
	return _bone;
}

/// @func setRagdollBoneJoint(_bone, _pivotParent, _halfConeAngle, _halfTwistAngle)
///
/// @desc Configures a cone joint for a ragdoll bone.
///
/// @param {Struct.GM3D_RagdollBone} _bone Bone to configure.
/// @param {Struct.GM3D_Vec3} _pivotParent Parent-local joint pivot.
/// @param {Real} _halfConeAngle Cone half-angle.
/// @param {Real} _halfTwistAngle Twist half-angle.
function setRagdollBoneJoint(
	_bone,
	_pivotParent,
	_halfConeAngle,
	_halfTwistAngle
)
{
	_bone.setJointType(GM3D_EPhysicsConstraintType.Cone);
	_bone.setJointPivot(new GM3D_Vec3());
	_bone.setJointPivotParent(_pivotParent);
	_bone.setJointHalfConeAngle(_halfConeAngle);
	_bone.setJointHalfTwistAngle(_halfTwistAngle);
	_bone.setJointLimitsEnabled(true);
}

/// @func createSampleHumanoidRagdoll()
///
/// @desc Builds the sample humanoid ragdoll.
///
/// @return {Struct.GM3D_Ragdoll} Configured ragdoll.
function createSampleHumanoidRagdoll()
{
	// Hips.
	var _root = makeRagdollBone("root", -1, 0.075, 0.05, new GM3D_Vec3(0.0, 0.15, 0.0), 6.0);

	// Torso.
	var _torso = makeRagdollBone("torso", 0, 0.125, 0.05, new GM3D_Vec3(0.0, 0.084, 0.0), 8.0);
	setRagdollBoneJoint(_torso, new GM3D_Vec3(0.0, 0.176, -0.029), 0.35, 0.3);

	// Head.
	var _head = makeRagdollBone("head", 1, 0.215, 0.05, new GM3D_Vec3(0.0, 0.185, 0.0), 3.0);
	setRagdollBoneJoint(_head, new GM3D_Vec3(0.0, 0.167, 0.026), 0.45, 0.5);

	// Arms.
	var _armLeft = makeSidewaysRagdollBone("arm-left", 1, 0.088, 0.055, new GM3D_Vec3(0.142, 0.0, 0.029), 0.8);
	setRagdollBoneJoint(_armLeft, new GM3D_Vec3(0.0999, 0.1116, 0.0115), 1.2, 1.4);

	var _armRight = makeSidewaysRagdollBone("arm-right", 1, 0.088, 0.055, new GM3D_Vec3(-0.142, 0.0, 0.029), 0.8);
	setRagdollBoneJoint(_armRight, new GM3D_Vec3(-0.0999, 0.1116, 0.0115), 1.2, 1.4);

	// Legs.
	var _legLeft = makeRagdollBone("leg-left", 0, 0.09, 0.05, new GM3D_Vec3(0.0, -0.088, 0.0), 2.5);
	setRagdollBoneJoint(_legLeft, new GM3D_Vec3(0.0836, 0.176, -0.029), 0.7, 0.2);

	var _legRight = makeRagdollBone("leg-right", 0, 0.09, 0.05, new GM3D_Vec3(0.0, -0.088, 0.0), 2.5);
	setRagdollBoneJoint(_legRight, new GM3D_Vec3(-0.0836, 0.176, -0.029), 0.7, 0.2);

	var _ragdoll = new GM3D_Ragdoll([_root, _torso, _head, _armLeft, _armRight, _legLeft, _legRight]);

	// Exclude overlapping parts.
	_ragdoll.addExtraCollisionExclusion(2, 3);
	_ragdoll.addExtraCollisionExclusion(2, 4);
	_ragdoll.addExtraCollisionExclusion(2, 0);
	_ragdoll.addExtraCollisionExclusion(0, 5);
	_ragdoll.addExtraCollisionExclusion(0, 6);
	_ragdoll.addExtraCollisionExclusion(5, 6);

	return _ragdoll;
}

/// @func findSkinnedMeshNode(_root)
///
/// @desc Finds the first skinned mesh node in a subtree.
///
/// @param {Struct.GM3D_Node} _root Root of the subtree to search.
///
/// @return {Struct.GM3D_Node|Undefined} First skinned mesh node, or undefined.
///
/// @self objSample
function findSkinnedMeshNode(_root)
{
	ragdollSkinNodeSearchResult = undefined;

	_root.forEachNode(function(_node)
	{
		if (ragdollSkinNodeSearchResult == undefined && _node.getSkinnedMeshComponent() != undefined)
		{
			ragdollSkinNodeSearchResult = _node;
		}
	});

	return ragdollSkinNodeSearchResult;
}
