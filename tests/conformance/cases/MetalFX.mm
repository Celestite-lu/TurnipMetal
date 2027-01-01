// SPDX-License-Identifier: BSD-2-Clause-Patent
// MetalFX runs its own shaders on the device, which it chooses by the family. The framework is asked by name, and what a picture of two
// colors becomes has to be a picture of the same two.
#import "../Metal4.h"
#include <array>
#include <cmath>
#include <dlfcn.h>

@protocol Effects
+ (BOOL)supportsDevice:(id<MTLDevice>)device;
+ (BOOL)supportsMetal4FX:(id<MTLDevice>)device;
- (id)newSpatialScalerWithDevice:(id<MTLDevice>)device;
- (id)newTemporalScalerWithDevice:(id<MTLDevice>)device;
- (id)newTemporalScalerWithDevice:(id<MTLDevice>)device compiler:(id<MTL4Compiler>)compiler;
- (id)newTemporalDenoisedScalerWithDevice:(id<MTLDevice>)device;
- (id)newFrameInterpolatorWithDevice:(id<MTLDevice>)device;
- (id)newFrameInterpolatorWithDevice:(id<MTLDevice>)device compiler:(id<MTL4Compiler>)compiler;
- (void)encodeToCommandBuffer:(id)commands;                  // of Metal 4 for an effect that a compiler of Metal 4 made
- (void)setWorldToViewMatrix:(simd_float4x4)matrix;
- (void)setViewToClipMatrix:(simd_float4x4)matrix;
@end

namespace {

using Half4 = std::array<__fp16, 4>;
using Half2 = std::array<__fp16, 2>;

constexpr NSUInteger small = 128, large = 256;

id descriptorOf(NSString *name, bool metal4 = false) {
    require(dlopen("/System/Library/Frameworks/MetalFX.framework/MetalFX", RTLD_LAZY), @"no MetalFX: %s", dlerror());
    Class<Effects> made = NSClassFromString(name);
    require(made, @"MetalFX has no %@", name);
    if (!(metal4 ? [made supportsMetal4FX:device] : [made supportsDevice:device])) {
        require(![device supportsFamily:MTLGPUFamilyApple7], @"the device is of the family Apple7, and %@ does not support it", name);
        refused(@"%@ does not support the device", name);
    }
    id descriptor = [(Class)made new];
    [descriptor setValuesForKeysWithDictionary:@{
        @"colorTextureFormat" : @(MTLPixelFormatRGBA16Float), @"outputTextureFormat" : @(MTLPixelFormatRGBA16Float),
        @"inputWidth" : @(small), @"inputHeight" : @(small), @"outputWidth" : @(large), @"outputHeight" : @(large),
    }];
    return descriptor;
}
id descriptorOfScene(NSString *name, bool metal4 = false) {
    id descriptor = descriptorOf(name, metal4);
    [descriptor setValue:@(MTLPixelFormatDepth32Float) forKey:@"depthTextureFormat"];
    [descriptor setValue:@(MTLPixelFormatRG16Float) forKey:@"motionTextureFormat"];
    return descriptor;
}

// For EFFECT, which names the usage it needs under KEY.
id<MTLTexture> image(id effect, NSString *key, MTLPixelFormat format, NSUInteger side) {
    const MTLTextureUsage usage = [[effect valueForKey:key] unsignedIntegerValue];
    id<MTLTexture> made = texture(textureDescriptor(format, side, side, usage | MTLTextureUsageShaderRead | MTLTextureUsageRenderTarget));
    return [device supportsFamily:MTLGPUFamilyMetal4] ? used(made) : made;
}
template <class T> id<MTLTexture> image(id effect, NSString *key, MTLPixelFormat format, NSUInteger side, T (^texel)(NSUInteger x, NSUInteger y)) {
    std::vector<T> texels(side * side);
    for (size_t i = 0; i < texels.size(); i++) texels[i] = texel(i % side, i / side);
    id<MTLTexture> made = image(effect, key, format, side);
    fill(made, texels.data(), sizeof(T));
    return made;
}

id<MTLTexture> twoColors(id effect, NSUInteger side) {
    return image<Half4>(effect, @"colorTextureUsage", MTLPixelFormatRGBA16Float, side, ^(NSUInteger x, NSUInteger) {
        return x < side / 2 ? Half4{0.75f, 0.25f, 0.125f, 1} : Half4{0.125f, 0.25f, 0.75f, 1};
    });
}

// Depth and motion of a scene in which nothing moves.
void setScene(id effect, NSUInteger side) {
    [effect setValue:image<float>(effect, @"depthTextureUsage", MTLPixelFormatDepth32Float, side, ^(NSUInteger, NSUInteger) { return 0.5f; })
              forKey:@"depthTexture"];
    [effect setValue:image<Half2>(effect, @"motionTextureUsage", MTLPixelFormatRG16Float, side, ^(NSUInteger, NSUInteger) { return Half2{}; })
              forKey:@"motionTexture"];
}
void setCamera(id interpolator) {
    [interpolator setValuesForKeysWithDictionary:@{
        @"deltaTime" : @(1.0f / 60), @"nearPlane" : @0.1f, @"farPlane" : @100.0f, @"fieldOfView" : @60.0f, @"aspectRatio" : @1.0f,
        @"motionVectorScaleX" : @1.0f, @"motionVectorScaleY" : @1.0f,
    }];
}

void expectTwoColors(id<MTLTexture> output, NSString *what) {
    const std::vector<Color> got = colors(output);
    for (size_t i = 0; i < got.size(); i++) {
        const size_t x = i % large, y = i / large;
        if (x > large / 2 - 24 && x < large / 2 + 24) continue;            // the filters soften the edge
        const Color want = x < large / 2 ? Color{0.75f, 0.25f, 0.125f, 1} : Color{0.125f, 0.25f, 0.75f, 1};
        for (int channel = 0; channel < 3; channel++)
            require(std::abs(got[i][channel] - want[channel]) < 0.05f, @"%@: pixel (%zu, %zu) is %@, not %@", what, x, y, text(got[i]), text(want));
    }
}

void encode(id effect, bool metal4) {
    if (metal4) run(^(id<MTL4CommandBuffer> commands) { [(id<Effects>)effect encodeToCommandBuffer:commands]; });
    else submit(^(id<MTLCommandBuffer> commands) { [(id<Effects>)effect encodeToCommandBuffer:commands]; });
}

// RESET: the key under which the first frame says that none came before it.
void scaleOverTime(id scaler, NSString *reset, bool metal4 = false) {
    id<MTLTexture> output = image(scaler, @"outputTextureUsage", MTLPixelFormatRGBA16Float, large);
    setScene(scaler, small);
    [scaler setValue:twoColors(scaler, small) forKey:@"colorTexture"];
    [scaler setValue:output forKey:@"outputTexture"];
    for (int frame = 0; frame < 4; frame++) {
        [scaler setValue:@(frame == 0) forKey:reset];
        render(passTo(output), ^(id<MTLRenderCommandEncoder>) {});         // so that no frame passes with the one before it
        encode(scaler, metal4);
        expectTwoColors(output, [NSString stringWithFormat:@"frame %d", frame]);
    }
}

void interpolate(id interpolator, bool metal4 = false) {
    id<MTLTexture> output = image(interpolator, @"outputTextureUsage", MTLPixelFormatRGBA16Float, large);
    setScene(interpolator, small);
    setCamera(interpolator);
    [interpolator setValuesForKeysWithDictionary:@{
        @"colorTexture" : twoColors(interpolator, large), @"prevColorTexture" : twoColors(interpolator, large), @"outputTexture" : output,
    }];
    encode(interpolator, metal4);
    expectTwoColors(output, @"between two frames");
}

}  // namespace

CASE("metalfx.spatial-scaler", 120) {
    id scaler = [(id<Effects>)descriptorOf(@"MTLFXSpatialScalerDescriptor") newSpatialScalerWithDevice:device];
    require(scaler, @"no spatial scaler");
    id<MTLTexture> output = image(scaler, @"outputTextureUsage", MTLPixelFormatRGBA16Float, large);
    [scaler setValue:twoColors(scaler, small) forKey:@"colorTexture"];
    [scaler setValue:output forKey:@"outputTexture"];
    encode(scaler, false);
    expectTwoColors(output, @"scaled");
}

CASE("metalfx.temporal-scaler", 120) {
    id scaler = [(id<Effects>)descriptorOfScene(@"MTLFXTemporalScalerDescriptor") newTemporalScalerWithDevice:device];
    require(scaler, @"no temporal scaler");
    scaleOverTime(scaler, @"reset");
}

CASE("metalfx.temporal-scaler-metal-4", 120) {
    id scaler = [(id<Effects>)descriptorOfScene(@"MTLFXTemporalScalerDescriptor", true) newTemporalScalerWithDevice:device compiler:metal4().compiler];
    require(scaler, @"no temporal scaler");
    scaleOverTime(scaler, @"reset", true);
}

CASE("metalfx.denoised-scaler", 120) {
    id descriptor = descriptorOfScene(@"MTLFXTemporalDenoisedScalerDescriptor");
    [descriptor setValuesForKeysWithDictionary:@{
        @"diffuseAlbedoTextureFormat" : @(MTLPixelFormatRGBA8Unorm), @"specularAlbedoTextureFormat" : @(MTLPixelFormatRGBA8Unorm),
        @"normalTextureFormat" : @(MTLPixelFormatRGBA16Float), @"roughnessTextureFormat" : @(MTLPixelFormatR16Float),
        @"requiresSynchronousInitialization" : @YES,
    }];
    id scaler = [(id<Effects>)descriptor newTemporalDenoisedScalerWithDevice:device];
    require(scaler, @"no denoised scaler");
    // A rough wall, which the light leaves in its own two colors.
    using Byte4 = std::array<uint8_t, 4>;
    [scaler setValuesForKeysWithDictionary:@{
        @"diffuseAlbedoTexture" : image<Byte4>(scaler, @"diffuseAlbedoTextureUsage", MTLPixelFormatRGBA8Unorm, small, ^(NSUInteger x, NSUInteger) {
            return x < small / 2 ? Byte4{191, 64, 32, 255} : Byte4{32, 64, 191, 255};
        }),
        @"specularAlbedoTexture" : image<Byte4>(scaler, @"specularAlbedoTextureUsage", MTLPixelFormatRGBA8Unorm, small, ^(NSUInteger, NSUInteger) {
            return Byte4{10, 10, 10, 255};
        }),
        @"normalTexture" : image<Half4>(scaler, @"normalTextureUsage", MTLPixelFormatRGBA16Float, small, ^(NSUInteger, NSUInteger) {
            return Half4{0, 0, 1, 0};
        }),
        @"roughnessTexture" : image<__fp16>(scaler, @"roughnessTextureUsage", MTLPixelFormatR16Float, small, ^(NSUInteger, NSUInteger) {
            return __fp16(1);
        }),
    }];
    [(id<Effects>)scaler setWorldToViewMatrix:matrix_identity_float4x4];
    [(id<Effects>)scaler setViewToClipMatrix:{{simd_make_float4(1, 0, 0, 0), simd_make_float4(0, 1, 0, 0), simd_make_float4(0, 0, 0, -1), simd_make_float4(0, 0, 0.1f, 0)}}];
    scaleOverTime(scaler, @"shouldResetHistory");
}

CASE("metalfx.frame-interpolator", 120) {
    id interpolator = [(id<Effects>)descriptorOfScene(@"MTLFXFrameInterpolatorDescriptor") newFrameInterpolatorWithDevice:device];
    require(interpolator, @"no frame interpolator");
    interpolate(interpolator);
}

CASE("metalfx.frame-interpolator-metal-4", 120) {
    id interpolator = [(id<Effects>)descriptorOfScene(@"MTLFXFrameInterpolatorDescriptor", true) newFrameInterpolatorWithDevice:device
                                                                                                                      compiler:metal4().compiler];
    require(interpolator, @"no frame interpolator");
    interpolate(interpolator, true);
}

