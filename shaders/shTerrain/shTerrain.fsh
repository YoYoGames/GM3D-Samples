////////////////////////////////////////////////////////////////////////////////
//
// Fragment shader for terrain.
//
// Blends up to 5 splatmap-driven material layers (layer 0 is always visible;
// layers 1-4 blend in through the red/green/blue/alpha channels of the
// splatmap), each with its own UV offset/repeat/rotation and normal map,
// tints the result with the colormap, then applies ambient, directional, and
// point lighting shadowed by the scene's shadow-casting light.
//
////////////////////////////////////////////////////////////////////////////////

// Varyings from vertex shader
varying vec3 vWorldNormal;
varying vec3 vWorldTangent;
varying float vWorldBitangentSign;
varying vec2 vTexCoord;
varying vec3 vWorldPosition;

// Layer textures
uniform sampler2D gLayer0;
uniform sampler2D gLayer1;
uniform sampler2D gLayer2;
uniform sampler2D gLayer3;
uniform sampler2D gLayer4;
uniform sampler2D gLayer0Normal;
uniform sampler2D gLayer1Normal;
uniform sampler2D gLayer2Normal;
uniform sampler2D gLayer3Normal;
uniform sampler2D gLayer4Normal;
uniform sampler2D gSplatmap;
uniform sampler2D gColormap;

// Per-layer UV offset/scale, rotation, and normal-map strength.
uniform vec4 gLayerUVOffsetScale[5];
uniform float gLayerUVRotation[5];
uniform float gLayerNormalScale[5];

// Per-layer 1-4 enabled flags (1.0 = enabled, 0.0 = disabled; layer 0 is
// always enabled).
uniform vec4 gLayerEnabled;

// Shadow uniforms
uniform vec3 gm_CameraPosition;
uniform mat4 gm_ShadowWorldToAtlas;
uniform float gm_ShadowNormalOffset;
uniform vec2 gm_ShadowTexelSize;
uniform vec2 gm_ShadowFadeRange;
uniform sampler2D gm_ShadowAtlas;

#define MAX_LIGHTS 8

// Lighting uniforms
uniform vec4 gm_AmbientColour;
uniform vec4 gm_Lights_Direction[MAX_LIGHTS]; // xyz = direction toward scene, w = enabled (1) or disabled (0)
uniform vec4 gm_Lights_PosRange[MAX_LIGHTS];  // xyz = world position, w = range (0 = disabled)
uniform vec4 gm_Lights_Colour[MAX_LIGHTS];    // rgb = colour
uniform int gm_ShadowLightIndex;
uniform int gm_ReceiveShadows;

// Applies this layer's UV offset, repeat scale, and rotation to the base
// (whole-terrain) UV coordinate.
vec2 applyLayerUV(vec2 baseUV, int i)
{
	vec4 offsetScale = gLayerUVOffsetScale[i];
	vec2 offset = offsetScale.xy;
	vec2 scale = offsetScale.zw;
	float rotation = gLayerUVRotation[i];

	vec2 scaled = baseUV * scale;
	float c = cos(rotation);
	float s = sin(rotation);
	vec2 rotated = vec2(
		scaled.x * c - scaled.y * s,
		scaled.x * s + scaled.y * c
	);
	return rotated + offset;
}

// Decodes a tangent-space normal map texel, applying this layer's normal
// strength and UV rotation (so the normal's XY stays consistent with its
// rotated albedo).
vec3 unpackNormal(vec3 texel, float scale, float rotation)
{
	vec3 n = texel * 2.0 - vec3(1.0, 1.0, 1.0);
	vec2 xy = n.xy * scale;
	float c = cos(rotation);
	float s = sin(rotation);
	vec2 rotatedXY = vec2(xy.x * c - xy.y * s, xy.x * s + xy.y * c);
	return normalize(vec3(rotatedXY, n.z));
}

// Samples one shadow-map texel with out-of-bounds coordinates treated as lit.
float sampleShadowTexel(vec2 texelPosition, float receiverDepth)
{
	vec2 sampleUV = (texelPosition + 0.5) * gm_ShadowTexelSize;
	if (sampleUV.x <= 0.0 || sampleUV.x >= 1.0 || sampleUV.y <= 0.0 || sampleUV.y >= 1.0) return 1.0;
	return receiverDepth <= texture2D(gm_ShadowAtlas, sampleUV).r ? 1.0 : 0.0;
}

// Interpolates filtered visibility from the surrounding shadow-map texels.
float sampleShadowBilinear(vec2 texelPosition, float receiverDepth)
{
	vec2 baseTexel = floor(texelPosition);
	vec2 texelFraction = fract(texelPosition);
	float lower = mix(
		sampleShadowTexel(baseTexel, receiverDepth),
		sampleShadowTexel(baseTexel + vec2(1.0, 0.0), receiverDepth),
		texelFraction.x
	);
	float upper = mix(
		sampleShadowTexel(baseTexel + vec2(0.0, 1.0), receiverDepth),
		sampleShadowTexel(baseTexel + vec2(1.0, 1.0), receiverDepth),
		texelFraction.x
	);
	return mix(lower, upper, texelFraction.y);
}

// Calculates filtered, distance-faded directional shadow visibility for a
// world-space position and the (already normal-mapped) surface normal there.
float sampleShadow(vec3 worldPos, vec3 worldNormal, float cameraDist)
{
	vec3 offsetPos = worldPos + worldNormal * gm_ShadowNormalOffset;
	vec4 atlasClip = gm_ShadowWorldToAtlas * vec4(offsetPos, 1.0);
	if (atlasClip.w <= 0.0) return 1.0;

	vec3 shadowCoord = atlasClip.xyz / atlasClip.w;
	if (shadowCoord.x <= 0.0 || shadowCoord.x >= 1.0 || shadowCoord.y <= 0.0 || shadowCoord.y >= 1.0
		|| shadowCoord.z <= 0.0 || shadowCoord.z >= 1.0) return 1.0;

	vec2 texelPosition = shadowCoord.xy / gm_ShadowTexelSize - 0.5;
	float visibility = 0.0;
	float totalWeight = 0.0;
	for (int y = -1; y <= 1; ++y) {
		float yWeight = y == 0 ? 2.0 : 1.0;
		for (int x = -1; x <= 1; ++x) {
			float xWeight = x == 0 ? 2.0 : 1.0;
			float weight = xWeight * yWeight;
			visibility += sampleShadowBilinear(texelPosition + vec2(float(x), float(y)), shadowCoord.z) * weight;
			totalWeight += weight;
		}
	}
	float shadowFactor = visibility / totalWeight;

	float fade = smoothstep(gm_ShadowFadeRange.x, gm_ShadowFadeRange.y, cameraDist);
	return mix(shadowFactor, 1.0, fade);
}

void main()
{
	vec4 splat = texture2D(gSplatmap, vTexCoord);

	vec2 uv0 = applyLayerUV(vTexCoord, 0);
	vec2 uv1 = applyLayerUV(vTexCoord, 1);
	vec2 uv2 = applyLayerUV(vTexCoord, 2);
	vec2 uv3 = applyLayerUV(vTexCoord, 3);
	vec2 uv4 = applyLayerUV(vTexCoord, 4);

	vec3 base = texture2D(gLayer0, uv0).rgb;
	vec3 l1 = texture2D(gLayer1, uv1).rgb;
	vec3 l2 = texture2D(gLayer2, uv2).rgb;
	vec3 l3 = texture2D(gLayer3, uv3).rgb;
	vec3 l4 = texture2D(gLayer4, uv4).rgb;

	vec3 colour = base;
	colour = mix(colour, l1, splat.r * gLayerEnabled.x);
	colour = mix(colour, l2, splat.g * gLayerEnabled.y);
	colour = mix(colour, l3, splat.b * gLayerEnabled.z);
	colour = mix(colour, l4, splat.a * gLayerEnabled.w);

	vec3 tint = texture2D(gColormap, vTexCoord).rgb;
	colour *= tint;

	vec3 n0 = unpackNormal(texture2D(gLayer0Normal, uv0).rgb, gLayerNormalScale[0], gLayerUVRotation[0]);
	vec3 n1 = unpackNormal(texture2D(gLayer1Normal, uv1).rgb, gLayerNormalScale[1], gLayerUVRotation[1]);
	vec3 n2 = unpackNormal(texture2D(gLayer2Normal, uv2).rgb, gLayerNormalScale[2], gLayerUVRotation[2]);
	vec3 n3 = unpackNormal(texture2D(gLayer3Normal, uv3).rgb, gLayerNormalScale[3], gLayerUVRotation[3]);
	vec3 n4 = unpackNormal(texture2D(gLayer4Normal, uv4).rgb, gLayerNormalScale[4], gLayerUVRotation[4]);

	vec3 tangentSpaceNormal = n0;
	tangentSpaceNormal = mix(tangentSpaceNormal, n1, splat.r * gLayerEnabled.x);
	tangentSpaceNormal = mix(tangentSpaceNormal, n2, splat.g * gLayerEnabled.y);
	tangentSpaceNormal = mix(tangentSpaceNormal, n3, splat.b * gLayerEnabled.z);
	tangentSpaceNormal = mix(tangentSpaceNormal, n4, splat.a * gLayerEnabled.w);
	tangentSpaceNormal = normalize(tangentSpaceNormal);

	vec3 n = normalize(vWorldNormal);
	vec3 t = normalize(vWorldTangent - n * dot(n, vWorldTangent));
	vec3 b = cross(n, t) * vWorldBitangentSign;
	mat3 tbn = mat3(t, b, n);
	vec3 worldNormal = normalize(tbn * tangentSpaceNormal);

	float cameraDist = distance(vWorldPosition, gm_CameraPosition);

	vec3 light = gm_AmbientColour.rgb;

	// Directional lights. Only the scene's designated shadow-casting light
	// (gm_ShadowLightIndex) samples terrain's own shadow map; other lights
	// light the surface unshadowed.
	for (int i = 0; i < MAX_LIGHTS; ++i) {
		vec3 L = -gm_Lights_Direction[i].xyz;
		if (dot(L, L) > 0.0001) {
			float NdotL = max(0.0, dot(worldNormal, normalize(L)));
			float shadow = 1.0;
			if (i == gm_ShadowLightIndex && gm_ReceiveShadows != 0) {
				shadow = sampleShadow(vWorldPosition, worldNormal, cameraDist);
			}
			light += NdotL * shadow * gm_Lights_Colour[i].rgb;
		}
	}

	// Point lights
	for (int i = 0; i < MAX_LIGHTS; ++i) {
		float range = gm_Lights_PosRange[i].w;
		if (range > 0.0) {
			vec3 toLight = gm_Lights_PosRange[i].xyz - vWorldPosition;
			float dist = length(toLight);
			float NdotL = max(0.0, dot(worldNormal, toLight / dist));
			float attenuation = clamp(1.0 - dist / range, 0.0, 1.0);
			light += NdotL * attenuation * gm_Lights_Colour[i].rgb;
		}
	}

	colour *= light;

	gl_FragColor = vec4(colour, 1.0);
}
