#include <stdint.h>

#define LEDS      (*(volatile uint32_t *)0x10000000)
#define UART_DATA (*(volatile uint32_t *)0x30000000)

void uart_putc(char c) {
    while (UART_DATA != 0) {
        // Vanta tills UART-skiftregistret ar klart
    }
    UART_DATA = (uint32_t)c;
}

void uart_puts(const char *s) {
    while (*s) {
        uart_putc(*s++);
    }
}

int main(void) {
    uart_puts("Hej fran mitt kiselchip!\n");

    uint32_t pattern = 1;
    while (1) {
        LEDS = pattern;
        pattern = (pattern >= 8) ? 1 : (pattern << 1);
    }
}
