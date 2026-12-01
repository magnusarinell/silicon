#include <stdint.h>

#define LEDS (*(volatile uint32_t *)0x10000000)

int main(void) {
    uint32_t pattern = 1;
    while (1) {
        LEDS = pattern;
        pattern = pattern << 1;
        if (pattern > 8) {
            pattern = 1;
        }
    }
}
