#include <stdint.h>

#define LEDS      (*(volatile uint32_t *)0x10000000)
#define UART_REG  (*(volatile uint32_t *)0x30000000)

void uart_putc(char c) {
    while (UART_REG & 1) {
        // Vanta tills tx_busy (bit 0) ar 0
    }
    UART_REG = (uint32_t)c;
}

void uart_puts(const char *s) {
    while (*s) {
        uart_putc(*s++);
    }
}

char uart_getc(void) {
    uint32_t val;
    do {
        val = UART_REG;
    } while ((val & 2) == 0); // Vanta tills rx_valid (bit 1) ar 1
    return (char)((val >> 8) & 0xFF);
}

int main(void) {
    uint32_t led_state = 0;
    LEDS = led_state;

    uart_puts("Redo! Tryck 1 eller 2 for att toggla LED:\n");

    while (1) {
        char c = uart_getc();
        if (c == '1') {
            led_state ^= 0x1; // Toggla bit 0
            LEDS = led_state;
            uart_puts((led_state & 0x1) ? "-> LED 1 PA\n" : "-> LED 1 AV\n");
        } else if (c == '2') {
            led_state ^= 0x2; // Toggla bit 1
            LEDS = led_state;
            uart_puts((led_state & 0x2) ? "-> LED 2 PA\n" : "-> LED 2 AV\n");
        } else {
            uart_puts("-> Fick: ");
            uart_putc(c);
            uart_putc('\n');
        }
    }
}
