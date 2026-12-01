import struct
raw = open("build/firmware.bin", "rb").read()
raw = raw.ljust((len(raw) + 3) // 4 * 4, b"\x00")
with open("build/firmware.hex", "w") as f:
    for (w,) in struct.iter_unpack("<I", raw):
        f.write(f"{w:08x}\n")
