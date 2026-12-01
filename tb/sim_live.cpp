#include <iostream>
#include <unistd.h>
#include <fcntl.h>
#include <termios.h>
#include "Vmy_soc.h"
#include "verilated.h"

struct termios orig_termios;
void reset_terminal() { tcsetattr(STDIN_FILENO, TCSANOW, &orig_termios); }

void set_raw_terminal() {
    tcgetattr(STDIN_FILENO, &orig_termios);
    atexit(reset_terminal);
    struct termios raw = orig_termios;
    raw.c_lflag &= ~(ICANON | ECHO);
    tcsetattr(STDIN_FILENO, TCSANOW, &raw);
    fcntl(STDIN_FILENO, F_SETFL, O_NONBLOCK);
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vmy_soc* top = new Vmy_soc;
    set_raw_terminal();

    std::cout << "--- Live-simulering igang! Tryck 1, 2 eller valfri tangent (Ctrl+C for att avsluta) ---\r\n" << std::flush;

    top->clk = 0;
    top->rst_n = 0;
    top->uart_rx = 1;

    // Reset i 10 klockcykler
    for (int i = 0; i < 20; i++) { top->clk = !top->clk; top->eval(); }
    top->rst_n = 1;

    // Tillstand for TX-mottagare (fran chipet)
    int rx_state = 0, rx_cnt = 0, rx_bit = 0;
    uint8_t rx_byte = 0;

    // Tillstand for RX-sandare (till chipet)
    uint16_t tx_shift = 0;
    int tx_bits = 0, tx_cnt = 0;

    uint8_t prev_leds = 0;

    while (!Verilated::gotFinish()) {
        // Klocka chipet (1 hel period = lag -> hog)
        top->clk = 0; top->eval();
        top->clk = 1; top->eval();

        // Visa nar lysdioderna andras pa chipet!
        if (top->leds != prev_leds) {
            prev_leds = top->leds;
            std::cout << "\r\n[CHIP LEDS = " << (int)top->leds << "]\r\n" << std::flush;
        }

        // 1. Las tangentbordet om vi inte redan haller pa att sanda en byte
        if (tx_bits == 0) {
            char c;
            if (read(STDIN_FILENO, &c, 1) > 0) {
                tx_shift = (1 << 9) | ((uint8_t)c << 1) | 0; // Stoppbit + 8 data + Startbit
                tx_bits = 10;
                tx_cnt = 0;
            }
        } else {
            top->uart_rx = tx_shift & 1;
            if (++tx_cnt == 16) {
                tx_cnt = 0;
                tx_shift >>= 1;
                tx_bits--;
            }
        }

        // 2. Avkoda uart_tx fran chipet
        if (rx_state == 0) {
            if (top->uart_tx == 0) { rx_state = 1; rx_cnt = 0; }
        } else if (rx_state == 1) {
            if (++rx_cnt == 8) { rx_state = 2; rx_cnt = 0; rx_bit = 0; rx_byte = 0; }
        } else if (rx_state == 2) {
            if (++rx_cnt == 16) {
                rx_cnt = 0;
                rx_byte |= (top->uart_tx << rx_bit);
                if (++rx_bit == 8) rx_state = 3;
            }
        } else if (rx_state == 3) {
            if (++rx_cnt == 16) {
                rx_state = 0;
                if (rx_byte == '\n') std::cout << "\r\n" << std::flush;
                else std::cout << (char)rx_byte << std::flush;
            }
        }
    }
    delete top;
    return 0;
}
