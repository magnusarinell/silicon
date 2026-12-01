PREFIX = riscv64-unknown-elf

.PHONY: all sw sim asic clean

all: sim

sw:
	mkdir -p build
	$(PREFIX)-gcc -march=rv32e -mabi=ilp32e -Os -nostdlib -ffreestanding -T sw/linker.ld sw/start.s sw/firmware.c -o build/firmware.elf
	$(PREFIX)-objcopy -O binary build/firmware.elf build/firmware.bin
	python3 sw/bin2hex.py

sim: sw
	iverilog -o build/soc.vvp rtl/picorv32.v rtl/soc.v tb/soc_tb.v
	vvp build/soc.vvp
	gtkwave build/soc.vcd &

asic: sw
	openlane config.json

clean:
	rm -rf build/*

live: sw
	verilator -Wall -Wno-fatal --cc rtl/soc.v rtl/picorv32.v --top-module my_soc --exe tb/sim_live.cpp -Mdir build/verilator
	make -C build/verilator -f Vmy_soc.mk Vmy_soc
	./build/verilator/Vmy_soc
