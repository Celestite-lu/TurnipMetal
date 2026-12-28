// SPDX-License-Identifier: BSD-2-Clause-Patent
// A draw has already kept its arguments alive. Looking up their access must reach the cached place without first retaining them.
#include "../driver/Hazards.h"

@interface Memory {
@public
    std::atomic<uint64_t> _place;
}
@end

extern "C" void registerRead(AccessTable<Memory> &table, Memory *__unsafe_unretained memory) {
    table[memory].reads |= bit(UnitVertex);
}
