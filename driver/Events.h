// SPDX-License-Identifier: BSD-2-Clause-Patent
#pragma once
#import "Barriers.h"

NS_ASSUME_NONNULL_BEGIN

// What the GPU waits for and signals: every event.
@protocol AdrenoTimeline <MTLEvent>
@property (readonly) adreno::Event *timeline;
@end

@interface AdrenoEvent : _MTLObjectWithLabel <AdrenoTimeline>
- (nullable instancetype)initWithDevice:(AdrenoDevice *)device;
@end

// IOSurface's, which other processes and the screen can wait for as well. To be made with one of the initializers of _MTLSharedEvent.
@interface AdrenoSharedEvent : _MTLSharedEvent <AdrenoTimeline>
- (nullable instancetype)withDevice:(AdrenoDevice *)device;
@end

// Orders the encoders of one queue. Work of an earlier command buffer is done with its memory before the next begins, so a fence only
// says something within a command buffer, which keeps what updated it there.
@interface AdrenoFence : _MTLFence
- (instancetype)initWithDevice:(AdrenoDevice *)device;
@end

NS_ASSUME_NONNULL_END
