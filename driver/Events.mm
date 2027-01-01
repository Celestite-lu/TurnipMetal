// SPDX-License-Identifier: BSD-2-Clause-Patent
#import "Events.h"

#include <algorithm>

@implementation AdrenoEvent {
    AdrenoDevice *__unsafe_unretained _device;
}
@synthesize timeline = _timeline;

- (instancetype)initWithDevice:(AdrenoDevice *)device {
    if (!(self = [super init]) || !(_timeline = adreno::makeEvent(device->_gpu, 0))) return nil;
    _device = device;
    return self;
}
- (void)dealloc {
    if (_timeline) adreno::freeEvent(_device->_gpu, _timeline);
}

- (id<MTLDevice>)device { return _device; }
- (BOOL)supportsRollback { return NO; }
- (BOOL)enableBarrier { return NO; }
- (void)setEnableBarrier:(BOOL)enable {}

@end

@implementation AdrenoSharedEvent {
    AdrenoDevice *__unsafe_unretained _device;
}
@synthesize timeline = _timeline;

- (instancetype)withDevice:(AdrenoDevice *)device {
    _device = device;
    return (_timeline = adreno::openEvent(device->_gpu, self.eventPort)) ? self : nil;
}
- (void)dealloc {
    if (_timeline) adreno::freeEvent(_device->_gpu, _timeline);
}

- (id<MTLDevice>)device { return _device; }
- (BOOL)enableBarrier { return NO; }
- (void)setEnableBarrier:(BOOL)enable {}

// The kernel tells IOSurface of a signal right after the command buffer is done, and this process may look in between.
- (uint64_t)signaledValue { return std::max(super.signaledValue, adreno::value(_timeline)); }
- (BOOL)waitUntilSignaledValue:(uint64_t)value timeoutMS:(uint64_t)milliseconds {
    return self.signaledValue >= value || [super waitUntilSignaledValue:value timeoutMS:milliseconds];
}

@end

@implementation AdrenoFence {
    AdrenoDevice *__unsafe_unretained _device;
}

- (instancetype)initWithDevice:(AdrenoDevice *)device {
    if ((self = [super init])) _device = device;
    return self;
}
- (id<MTLDevice>)device { return _device; }

@end
