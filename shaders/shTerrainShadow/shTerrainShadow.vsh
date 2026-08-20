////////////////////////////////////////////////////////////////////////////////
//
// Vertex shader for terrain shadow geometry.
//
// Transforms vertex position to directional shadow-map clip space. Terrain
// layers have no alpha-cutout mask, so no texture coordinate is needed.
//
////////////////////////////////////////////////////////////////////////////////

// Attributes
attribute vec3 in_Position;

void main()
{
	gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
}
