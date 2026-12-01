#include <stdint.h>

#define LEDS     (*(volatile uint32_t *)0x10000000)
#define SYNTH    (*(volatile uint32_t *)0x40000000)

#define NOTE_G4  6577
#define NOTE_A4  7382
#define NOTE_B4  8286
#define NOTE_C5  8779
#define NOTE_D5  9854
#define NOTE_E5  11061
#define REST     0

static const uint32_t notes[] = {
    NOTE_C5, NOTE_A4, NOTE_C5, NOTE_B4, NOTE_C5, NOTE_B4, NOTE_G4,
    NOTE_A4, NOTE_E5, NOTE_D5, NOTE_C5, NOTE_B4, NOTE_C5, NOTE_B4, NOTE_G4,
    NOTE_C5, NOTE_A4, NOTE_C5, NOTE_B4, NOTE_C5, NOTE_B4, NOTE_G4,
    NOTE_A4, NOTE_A4, NOTE_G4, NOTE_A4, NOTE_G4, NOTE_C5
};

static const uint32_t durs[] = {
    11000, 11000, 11000, 11000, 11000, 11000, 26000,
    11000, 11000, 11000, 11000, 11000, 11000, 11000, 26000,
    11000, 11000, 11000, 11000, 11000, 11000, 26000,
    11000, 11000, 11000, 11000, 11000, 32000
};

void delay_cycles(volatile uint32_t count) {
    while (count--) {
        __asm__ volatile ("nop");
    }
}

void play_note(uint32_t freq_step, uint32_t duration, uint8_t led) {
    LEDS = led;
    SYNTH = freq_step;
    delay_cycles(duration);
    SYNTH = REST;
    delay_cycles(1500);
}

int main(void) {
    for (int i = 0; i < 28; i++) {
        play_note(notes[i], durs[i], (i & 0xF));
    }

    SYNTH = REST;
    LEDS = 0xF;
    while (1) {}
}
