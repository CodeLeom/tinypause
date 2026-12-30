#pragma once
#include <stdbool.h>
typedef struct { double deadline, since; bool holding; } Lock;
// Zero seconds selects manual unlock with no deadline.
static inline Lock beginLock(double now, double seconds) {
    return (Lock){.deadline = seconds > 0 ? now + seconds : 0};
}
static inline bool released(Lock *lock, double now, bool chord) {
    if (chord && !lock->holding) lock->since = now;
    lock->holding = chord;
    return (lock->deadline > 0 && now >= lock->deadline) || (chord && now - lock->since >= 2.0);
}
// Trigger once on release, even if the modifiers are released first.
static inline bool toggleRelease(bool *pending, bool down, bool chord) {
    bool fire = !down && *pending;
    *pending = down && chord;
    return fire;
}
