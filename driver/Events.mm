// SPDX-License-Identifier: BSD-2-Clause-Patent
#import "Events.h"

@implementation AdrenoEvent {
    AdrenoDevice *__unsafe_unretained _device;
}

- (instancetype)initWithDevice:(AdrenoDevice *)device {
    if (!(self = [super init])) return nil;
    _device = device;
    return (_event = adreno::openEvent(device->_gpu, self.eventPort)) ? self : nil;
}
- (instancetype)initWithDevice:(AdrenoDevice *)device options:(NSInteger)options {
    if (!(self = [super initWithOptions:options])) return nil;
    _device = device;
    return (_event = adreno::openEvent(device->_gpu, self.eventPort)) ? self : nil;
}
- (instancetype)initWithDevice:(AdrenoDevice *)device handle:(MTLSharedEventHandle *)handle {
    if (!(self = [super initWithSharedEventHandle:handle])) return nil;
    _device = device;
    return (_event = adreno::openEvent(device->_gpu, self.eventPort)) ? self : nil;
}
- (instancetype)initWithDevice:(AdrenoDevice *)device port:(mach_port_t)port {
    if (!(self = [super initWithMachPort:port])) return nil;
    _device = device;
    return (_event = adreno::openEvent(device->_gpu, self.eventPort)) ? self : nil;
}

- (void)dealloc {
    if (_event) adreno::freeEvent(_device->_gpu, _event);
}

- (id<MTLDevice>)device { return _device; }
- (BOOL)enableBarrier { return NO; }
- (void)setEnableBarrier:(BOOL)enable {}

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
