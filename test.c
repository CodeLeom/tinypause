#include "Lock.h"
#include <assert.h>
int main(void) {
    bool pending=false;
    assert(!toggleRelease(&pending,true,false));
    assert(!toggleRelease(&pending,false,true));
    assert(!toggleRelease(&pending,true,true));
    assert(toggleRelease(&pending,false,false));
    assert(!toggleRelease(&pending,false,false));
    Lock l = {.deadline=15};
    assert(!released(&l,0,false));
    assert(!released(&l,1,true));
    assert(!released(&l,2.99,true));
    assert(!released(&l,3,false));
    assert(!released(&l,4,true));
    assert(!released(&l,5,true));
    assert(released(&l,6,true));
    l=(Lock){.deadline=15};
    assert(!released(&l,14.99,false));
    assert(released(&l,15,false));
    assert(released(&l,16,true));

    l = beginLock(100,0);
    assert(!released(&l,1900,false));
    assert(!released(&l,86500,false));
    assert(!released(&l,86501,true));
    assert(released(&l,86503,true));
    double durations[] = {15,300,900,1800,3600};
    for (int i=0;i<5;i++) {
        l = beginLock(100,durations[i]);
        assert(!released(&l,99.99+durations[i],false));
        assert(released(&l,100+durations[i],false));
    }
}
