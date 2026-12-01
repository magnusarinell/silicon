import subprocess, wave, struct

# 1. Las digitala 6-bitars prover fran Verilog-simuleringen
samples = []
with open("build/dac_samples.txt") as f:
    for line in f:
        t_ns, val = map(int, line.split())
        samples.append((t_ns * 1e-9, val))

# 2. Skapa 6 st PWL-filer (0V eller 1.8V Sky130 VDD)
for bit in range(6):
    with open(f"build/d{bit}.pwl", "w") as pf:
        for t, val in samples:
            v = 1.8 if ((val >> bit) & 1) else 0.0
            pf.write(f"{t:.9f} {v}\n")

t_end = samples[-1][0]
dt = 1.0 / 44100.0

# 3. Bygg SPICE-natlista med ngspice filesource + CMOS-buffertar + R-2R DAC + RC-filter!
spice_netlist = f"""* SkyWater 130nm 6-bit R-2R DAC + Analogt Rekonstruktionsfilter
.model nfet18 nmos (level=1 vto=0.45 kp=200u)
.model pfet18 pmos (level=1 vto=-0.45 kp=80u)

Vdd vdd 0 1.8

.subckt cmos_buf in out vdd
Mp1 n1 in vdd vdd pfet18 w=4u l=0.15u
Mn1 n1 in 0   0   nfet18 w=2u l=0.15u
Mp2 out n1 vdd vdd pfet18 w=8u l=0.15u
Mn2 out n1 0   0   nfet18 w=4u l=0.15u
.ends

.model fsrc0 filesource (file="build/d0.pwl" amploffset=[0] amplscale=[1] timeoffset=0 timescale=1 timerelative=false amplstep=false)
.model fsrc1 filesource (file="build/d1.pwl" amploffset=[0] amplscale=[1] timeoffset=0 timescale=1 timerelative=false amplstep=false)
.model fsrc2 filesource (file="build/d2.pwl" amploffset=[0] amplscale=[1] timeoffset=0 timescale=1 timerelative=false amplstep=false)
.model fsrc3 filesource (file="build/d3.pwl" amploffset=[0] amplscale=[1] timeoffset=0 timescale=1 timerelative=false amplstep=false)
.model fsrc4 filesource (file="build/d4.pwl" amploffset=[0] amplscale=[1] timeoffset=0 timescale=1 timerelative=false amplstep=false)
.model fsrc5 filesource (file="build/d5.pwl" amploffset=[0] amplscale=[1] timeoffset=0 timescale=1 timerelative=false amplstep=false)

a0 %vd([in0 0]) fsrc0
a1 %vd([in1 0]) fsrc1
a2 %vd([in2 0]) fsrc2
a3 %vd([in3 0]) fsrc3
a4 %vd([in4 0]) fsrc4
a5 %vd([in5 0]) fsrc5

Xbuf0 in0 b0 vdd cmos_buf
Xbuf1 in1 b1 vdd cmos_buf
Xbuf2 in2 b2 vdd cmos_buf
Xbuf3 in3 b3 vdd cmos_buf
Xbuf4 in4 b4 vdd cmos_buf
Xbuf5 in5 b5 vdd cmos_buf

* R-2R Motstandsstege (R = 10 kOhm, 2R = 20 kOhm)
R2R_0 b0 n0 20k
Rterm 0  n0 20k
R_01  n0 n1 10k
R2R_1 b1 n1 20k
R_12  n1 n2 10k
R2R_2 b2 n2 20k
R_23  n2 n3 10k
R2R_3 b3 n3 20k
R_34  n3 n4 10k
R2R_4 b4 n4 20k
R_45  n4 vdac 10k
R2R_5 b5 vdac 20k

* Analogt RC-lagpassfilter (tar bort digitalt trappstegsbrus -> mjuk sinusvag!)
Rfilt vdac audio_out 2.2k
Cfilt audio_out 0 15n

.tran {dt:.9f} {t_end:.9f}
.control
run
wrdata build/analog_audio.txt v(audio_out)
quit
.endc
.end
"""

with open("build/dac.sp", "w") as f:
    f.write(spice_netlist)

print("Kor analog SPICE-simulering av R-2R DAC pa transistorniva...")
subprocess.run(["ngspice", "-b", "build/dac.sp"], check=True)

# 4. Konvertera analog utspanning (0..1.8V) till 16-bitars WAV-fil!
volts = []
with open("build/analog_audio.txt") as f:
    for line in f:
        parts = line.split()
        if len(parts) >= 2:
            volts.append(float(parts[1]))

v_mid = sum(volts) / len(volts)
v_max = max(abs(v - v_mid) for v in volts) or 1.0

with wave.open("build/sonic.wav", "w") as wf:
    wf.setnchannels(1)
    wf.setsampwidth(2)
    wf.setframerate(44100)
    for v in volts:
        pcm = int(((v - v_mid) / v_max) * 28000)
        pcm = max(-32767, min(32767, pcm))
        wf.writeframes(struct.pack("<h", pcm))

print(f"Fardigt! Skapade build/sonic.wav ({len(volts)/44100:.2f} sekunder analogt ljud!)")
