////////////////////////////////////////////////////////////////////////////////
//
// Parent object for all samples, defining shared code.
//
////////////////////////////////////////////////////////////////////////////////

// The sample's title
sampleTitle = "Base Sample";

// The sample's description
sampleDesc = "";

// The main scene that we will spawn individual models into
scene = GM3D_Scene.createEmpty();

// An array of all scenes loaded from glTF files
assets = [];

// A renderer used to draw scenes
renderer = new GM3D_Renderer();
