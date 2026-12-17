#version 120

uniform vec3 fg_SunDirection;
#pragma import_defines(FG_APPLE_BUILTINS)
#ifdef FG_APPLE_BUILTINS
varying vec4 als_FrontMaterial_diffuse;
varying float als_FrontMaterial_shininess;
varying vec4 als_FrontMaterial_specular;
varying vec4 als_LightModel_ambient;
varying vec4 als_LightSource0_halfVector;
varying vec4 als_LightSource0_specular;
#endif

uniform bool shadows_enabled;

uniform mat4 fg_LightMatrix_csm0;
uniform mat4 fg_LightMatrix_csm1;
uniform mat4 fg_LightMatrix_csm2;
uniform mat4 fg_LightMatrix_csm3;

varying vec4 lightSpacePos[4];

// Intel's Windows GL driver rejects "const array = type[N](...)" array
// constructor initializers, so use a lookup function instead.
float normalOffsetScale(int i)
{
    if (i == 0) return 0.0;
    else if (i == 1) return 0.1;
    else if (i == 2) return 0.3;
    else return 1.0;
}

void setupShadows(vec4 eyeSpacePos)
{
#ifdef FG_APPLE_BUILTINS
    // Keep material/light state in the vertex stage: the Apple compatibility
    // driver can mis-map built-in uniforms referenced by both stages.
    // Assign these even when shadows are disabled.
    als_FrontMaterial_diffuse = gl_FrontMaterial.diffuse;
    als_FrontMaterial_shininess = gl_FrontMaterial.shininess;
    als_FrontMaterial_specular = gl_FrontMaterial.specular;
    als_LightModel_ambient = gl_LightModel.ambient;
    als_LightSource0_halfVector = gl_LightSource[0].halfVector;
    als_LightSource0_specular = gl_LightSource[0].specular;
#endif

    if (!shadows_enabled)
        return;

    vec3 normal = gl_NormalMatrix * gl_Normal;

    vec3 toLight = normalize(fg_SunDirection);
    float costheta = dot(normal, toLight);
    float slopeScale = clamp(1.0 - costheta, 0.0, 1.0);

    vec4 offsetPos[4];
    for (int i = 0; i < 4; i++) {
        float normalOffset = normalOffsetScale(i) * slopeScale;
        offsetPos[i] = eyeSpacePos + vec4(normal * normalOffset, 0.0);
    }

    vec4 offsetPosLightSpace[4];
    offsetPosLightSpace[0] = fg_LightMatrix_csm0 * offsetPos[0];
    offsetPosLightSpace[1] = fg_LightMatrix_csm1 * offsetPos[1];
    offsetPosLightSpace[2] = fg_LightMatrix_csm2 * offsetPos[2];
    offsetPosLightSpace[3] = fg_LightMatrix_csm3 * offsetPos[3];

    lightSpacePos[0] = fg_LightMatrix_csm0 * eyeSpacePos;
    lightSpacePos[1] = fg_LightMatrix_csm1 * eyeSpacePos;
    lightSpacePos[2] = fg_LightMatrix_csm2 * eyeSpacePos;
    lightSpacePos[3] = fg_LightMatrix_csm3 * eyeSpacePos;

    // Offset only in UV space
    for (int i = 0; i < 4; i++)
        lightSpacePos[i].xy = offsetPosLightSpace[i].xy;
}
