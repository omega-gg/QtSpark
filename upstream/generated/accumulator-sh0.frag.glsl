precision highp float;
precision highp int;
precision highp sampler2D;
precision highp usampler2D;
precision highp isampler2D;
precision highp sampler2DArray;
precision highp usampler2DArray;
precision highp isampler2DArray;
precision highp sampler3D;
precision highp usampler3D;
precision highp isampler3D;

#include <splatDefines>

uniform uint targetLayer;
uniform int targetBase;
uniform int targetCount;

layout(location = 0) out uvec4 target;
layout(location = 1) out vec4 target3;

struct PackedSplats {
  usampler2DArray textureArray;
  int numSplats;
  vec4 rgbMinMaxLnScaleMinMax;
  bool lodOpacity;
};

uniform PackedSplats packedSplats_15;

uniform usampler2D lodIndices_17;

uniform int value_18;

uniform bool value_19;

uniform int value_20;

struct Gsplat {
  vec3 center;
  uint flags;
  vec3 scales;
  int index;
  vec4 quaternion;
  vec4 rgba;
};
const uint GSPLAT_FLAG_ACTIVE = 1u << 0u;

bool isGsplatActive(uint flags) {
  return (flags & GSPLAT_FLAG_ACTIVE) != 0u;
}

bool readPackedArray(usampler2DArray texture, int numSplats, vec4 rgbMinMaxLnScaleMinMax, int index, out Gsplat gsplat) {
  if ((index >= 0) && (index < numSplats)) {
    uvec4 packedData = texelFetch(texture, splatTexCoord(index), 0);
    unpackSplatEncoding(packedData, gsplat.center, gsplat.scales, gsplat.quaternion, gsplat.rgba, rgbMinMaxLnScaleMinMax);
    return true;
  } else {
    return false;
  }
}

uniform float value_21;

uniform vec4 value_22;

uniform vec3 value_23;

uniform vec4 value_25;

uniform vec3 value_5;

uniform vec3 value_9;

uniform bool value_10;

uniform bool value_11;

void produceSplat(int _index) {
    // DynoBlock(_index) => ()
    {
        // DynoBlock(_index) => (gsplat_2)
        Gsplat gsplat_2;
        {
            // DynoPackedSplats() => (packedSplats_15)
            
            // DynoUsampler2D() => (lodIndices_17)
            
            // DynoInt() => (value_18)
            
            // DynoBool() => (value_19)
            
            // DynoInt() => (value_20)
            
            // Dyno(lodIndices_17, _index, value_18, value_19, value_20) => (index_16)
            int index_16;
            {
                int index = _index;
                if (value_20 < 0) {
                  if (index >= value_18) {
                    return;
                  }
                  if (value_19) {
                    ivec2 lodIndexCoord = ivec2((index >> 2) & 4095, index >> 14);
                    uint splatIndex = texelFetch(lodIndices_17, lodIndexCoord, 0)[index & 3];
                    index_16 = int(splatIndex);
                  } else {
                    index_16 = index;
                  }
                } else {
                  int start = value_20 << 16;
                  if (index >= 65536) {
                    return;
                  }
                  index_16 = start + index;
                }
            }
            
            // ReadPackedSplat(packedSplats_15, index_16) => (gsplat_14)
            Gsplat gsplat_14;
            {
                gsplat_14.flags = 0u;
                if (readPackedArray(packedSplats_15.textureArray, packedSplats_15.numSplats, packedSplats_15.rgbMinMaxLnScaleMinMax, index_16, gsplat_14)) {
                  if (packedSplats_15.lodOpacity) {
                    gsplat_14.rgba.a = 2.0 * gsplat_14.rgba.a;
                  }
                  bool zeroSize = all(equal(gsplat_14.scales, vec3(0.0, 0.0, 0.0)));
                  gsplat_14.flags = zeroSize ? 0u : GSPLAT_FLAG_ACTIVE;
                }
                gsplat_14.index = index_16;
            }
            
            // DynoFloat() => (value_21)
            
            // DynoVec4() => (value_22)
            
            // DynoVec3() => (value_23)
            
            // TransformGsplat(gsplat_14, value_21, value_22, value_23) => (gsplat_13)
            Gsplat gsplat_13;
            {
                gsplat_13 = gsplat_14;
                if (isGsplatActive(gsplat_13.flags)) {
                    gsplat_13.center *= value_21;
                    gsplat_13.center = quatVec(value_22, gsplat_13.center);
                    gsplat_13.center += value_23;
                    gsplat_13.scales *= value_21;
                    gsplat_13.quaternion = quatQuat(value_22, gsplat_13.quaternion);
                }
            }
            
            // DynoVec4() => (value_25)
            
            // SplitGsplat(gsplat_13) => (rgba_26)
            vec4 rgba_26;
            {
                rgba_26 = gsplat_13.rgba;
            }
            
            // Mul(value_25, rgba_26) => (product_24)
            vec4 product_24;
            {
                product_24 = value_25 * rgba_26;
            }
            
            // CombineGsplat(gsplat_13, product_24) => (gsplat_2)
            {
                gsplat_2.flags = gsplat_13.flags;
                gsplat_2.index = gsplat_13.index;
                gsplat_2.center = gsplat_13.center;
                gsplat_2.scales = gsplat_13.scales;
                gsplat_2.quaternion = gsplat_13.quaternion;
                gsplat_2.rgba = product_24;
            }
        }
        
        // SplitGsplat(gsplat_2) => (center_4)
        vec3 center_4;
        {
            center_4 = gsplat_2.center;
        }
        
        // DynoVec3() => (value_5)
        
        // Sub(center_4, value_5) => (difference_3)
        vec3 difference_3;
        {
            difference_3 = center_4 - value_5;
        }
        
        // SplitGsplat(gsplat_2) => (opacity_7)
        float opacity_7;
        {
            opacity_7 = gsplat_2.rgba.a;
        }
        
        // Mul(opacity_7, 0.5) => (product_6)
        float product_6;
        {
            product_6 = opacity_7 * 0.5;
        }
        
        // CombineGsplat(gsplat_2, difference_3, product_6) => (gsplat_1)
        Gsplat gsplat_1;
        {
            gsplat_1.flags = gsplat_2.flags;
            gsplat_1.index = gsplat_2.index;
            gsplat_1.center = difference_3;
            gsplat_1.scales = gsplat_2.scales;
            gsplat_1.quaternion = gsplat_2.quaternion;
            gsplat_1.rgba = gsplat_2.rgba;
            gsplat_1.rgba.a = product_6;
        }
        
        // OutputPackedSplat(gsplat_1, vec4(0.0, 1.0, -12.0, 9.0)) => ()
        {
            if (isGsplatActive(gsplat_1.flags)) {
              target = packSplatEncoding(gsplat_1.center, gsplat_1.scales, gsplat_1.quaternion, gsplat_1.rgba, vec4(0.0, 1.0, -12.0, 9.0));
            } else {
              target = uvec4(0u, 0u, 0u, 0u);
            }
        }
        
        // DynoVec3() => (value_9)
        
        // DynoBool() => (value_10)
        
        // DynoBool() => (value_11)
        
        // OutputSplatDepth(gsplat_2, value_5, value_9, value_10, value_11) => ()
        {
            float metric = 1.0 / 0.0;
            if (isGsplatActive(gsplat_2.flags)) {
              vec3 center = gsplat_2.center - value_5;
              if (value_10) {
                metric = length(center);
              } else {
                float bias = 100.0; // reduce popping
                metric = dot(center, value_9) + bias;
              }
            }
            target3 = value_11 ? floatToVec4(metric) : vec4(floatToVec2(metric), 0.0, 0.0);
        }
    }
}

void main() {
    int targetIndex = int(targetLayer << SPLAT_TEX_LAYER_BITS) + int(uint(gl_FragCoord.y) << SPLAT_TEX_WIDTH_BITS) + int(gl_FragCoord.x);
    int index = targetIndex - targetBase;

    
    target = uvec4(0u, 0u, 0u, 0u);

    
    target3 = floatToVec4(1.0 / 0.0);

    if ((index >= 0) && (index < targetCount)) {
        produceSplat(index);
    }
}