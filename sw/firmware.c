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
    uart_puts("Redo! Skicka 1 eller 2:\n");

    while (1) {
        char c = uart_getc();
        if (c == '1') {
            LEDS = 0x1;
            uart_puts("-> LED 1 PA!\n");
        } else if (c == '2') {
            LEDS = 0x2;
            uart_puts("-> LED 2 PA!\n");
        } else {
            uart_puts("-> Fick: ");
            uart_putc(c);
            uart_putc('\n');
        }
    }
}
