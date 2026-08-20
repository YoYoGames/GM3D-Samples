////////////////////////////////////////////////////////////////////////////////
//
// Vertex shader for terrain.
//
// Transforms vertex position and TBN frame to world space, and passes the
// base texture coordinate through for the fragment stage's per-layer UV
// transforms.
//
////////////////////////////////////////////////////////////////////////////////

// Attributes
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec2 in_TextureCoord;
attribute vec4 in_Tangent;

// Varyings
varying vec3 vWorldNormal;
varying vec3 vWorldTangent;
varying float vWorldBitangentSign;
varying vec2 vTexCoord;
varying vec3 vWorldPosition;

void main()
{
	vec4 p = vec4(in_Position, 1.0);

	mat3 worldMat3 = mat3(gm_Matrices[MATRIX_WORLD]);
	vWorldNormal = normalize(worldMat3 * in_Normal);
	vWorldTangent = normalize(worldMat3 * in_Tangent.xyz);
	vWorldBitangentSign = in_Tangent.w;

	vec4 worldPos = gm_Matrices[MATRIX_WORLD] * p;
	vWorldPosition = worldPos.xyz;

	gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * p;
	vTexCoord = in_TextureCoord;
}
