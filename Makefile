PREFIX = riscv64-unknown-elf

all: sim

sw:
	mkdir -p build
	$(PREFIX)-gcc -march=rv32e -mabi=ilp32e -Os -nostdlib -ffreestanding -T sw/linker.ld sw/start.s sw/firmware.c -o build/firmware.elf
	$(PREFIX)-objcopy -O binary build/firmware.elf build/firmware.bin
	python3 -c 'import struct; raw=open("build/firmware.bin","rb").read(); words=[f"{w:08x}" for (w,) in struct.iter_unpack("<I", raw.ljust((len(raw)+3)//4*4, b"\x00"))]; open("build/firmware.hex","w").write("\n".join(words)+"\n")'

sim: sw
	iverilog -o build/soc.vvp rtl/picorv32.v rtl/soc.v tb/soc_tb.v
	vvp build/soc.vvp
	gtkwave build/soc.vcd &

asic: sw
	openlane config.json

clean:
	rm -rf build/*
