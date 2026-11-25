# MAGIE Pulser Interposer

Adapter between the [MAGIE baseboard](../baseboard) and two [MAGIE pulser frontends](../pulser_frontend). It plugs onto the baseboard's 240-pin expansion connector (J18) and carries two PCIe x16 sockets for the frontends' host card edge. **FE0** gets the full interface: pulser control, AFE control, ADC clock, SYSREF and eight JESD204B receive lanes. **FE1** gets the pulser control and the board management only.

Two Raspberry Pi CSI-2 camera connectors can be fitted instead of six of the JESD204B lanes.


## Status

| Revision | Date | Status |
|---|---|---|
| **0.1** | 2026-11 | **Current sources.** Not yet manufactured or tested. |

## Board overview

| Item | Value |
|---|---|
| Size | 95.00 mm × 135.00 mm |
| Layers | 6 copper layers, 1.57 mm FR-4 (JLCPCB JLC06161H-3313); ENIG finish |
| Minimum track / clearance | 0.10 mm / 0.09 mm |
| Minimum via drill | 0.20 mm |
| Baseboard interface | Samtec SEAM-40-03.0-L-06-2-A-K-TR (J14), mates the baseboard's SEAF connector J18 |
| Frontend interface | 2 × Amphenol CEE016411140311 PCIe x16 sockets (J19_F0, J19_F1) for the frontends' card edge J4 |
| Components | Top side only |
| EDA tool | KiCad 10.0 |

### Stack-up

| Layer | Function | Copper | Dielectric below |
|---|---|---|---|
| F.Cu | Signal / components | 35 µm | 0.099 mm FR-4 prepreg (3313) |
| In1 | GND | 15 µm | 0.55 mm FR-4 core |
| In2 | Signal | 15 µm | 0.109 mm FR-4 prepreg (2116) |
| In3 | GND | 15 µm | 0.55 mm FR-4 core |
| In4 | GND | 15 µm | 0.099 mm FR-4 prepreg (3313) |
| B.Cu | Signal | 35 µm | – |

Controlled impedance, ±10 %:

| Type | F.Cu / B.Cu | In2 |
|---|---|---|
| 100 Ω differential (width / gap) | 0.12 mm / 0.20 mm | 0.11 mm / 0.20 mm |
| 50 Ω single-ended (width) | 0.15 mm | 0.14 mm |

The fabrication drawing (board characteristics, stack-up, drill table, impedance tables and notes) is on the User.Comments layer of the PCB.

### Functional blocks


**Pulser control.** Seven TI DS90LV001 buffers per frontend (`U14_Fx`–`U20_Fx`) convert the single-ended 1.8 V signals from the baseboard's HDA bank into the LVDS pulser signals TRIG, CLKSER, DIN0, DIN1, DIN2, DIN3 and CLKSYS, in that order. ENSER and DOUT pass directly.

**Board management.** A TCA9543A I²C switch (U1) connects the host I²C bus to either frontend. Each branch has a TCA9803 level translator (`U5_Fx`, 1.8 V to 3.3 V) and a TCA9534 I/O expander (`U3_Fx`). The expander drives the AFE chip selects (P0–P3), AFE_DIG_EN (P4) and AFE_PDN_FAST (P7), and reads the frontend's sideband interrupt (P5). The expander interrupts go to the switch, which merges the two branches into HOST.IRQ.

**Card enable.** U6_F2 turns `EN_CARDS` from the baseboard into the open-drain card enable `EN_CARD_GBL`. Both frontends share it. `EN_CARDS` is pulled down, so the frontends stay disabled until the host drives it high. On each frontend slot, an RC delay (about 10 ms) enables the LVDS buffers after the card enable.

**JESD204B, clocks and cameras.** The eight FE0 JESD204B lanes and the FPGA reference clock, SYSREF and ~SYNC use the baseboard's HPA bank. U.FL connectors bring in the FPGA reference clock, the FPGA SYSREF, and the FE0 AFE SYSREF and ADC clock from an external clock source.

Zero-ohm links select the population of the camera lanes:

| Camera | HPA pairs | JESD204B lanes shared | Default (JESD204B) | CSI-2 |
|---|---|---|---|---|
| J15 | 05_CC, 06, 07 | RX0–RX2 | R201–R206 fitted | R207–R212 fitted |
| J30 | 10_CC, 11, 12 | RX4–RX6 | R213–R218 fitted | R219–R224 fitted |

Fit only one side of each link. The default population keeps all eight JESD204B lanes.

### I²C addresses

The addresses are 7-bit.

| Device | Ref. | Address |
|---|---|---|
| I²C switch | U1 | 0x70 |
| I/O expander, FE0 branch | U3_F0 | 0x27 |
| I/O expander, FE1 branch | U3_F1 | 0x27 |

The frontend's own devices are behind the switch as well ([pulser frontend SMBus addresses](../pulser_frontend/README.md#smbus-addresses)). Both branches use the same addresses, so enable one branch at a time.

## Connectors and headers

| Ref. | Function |
|---|---|
| J14 | Baseboard expansion connector (mates baseboard J18) |
| J19_F0, J19_F1 | PCIe x16 sockets for pulser frontends FE0 and FE1 |
| J16 | Rail header: 3V3SB and 1V8 supply (see [Power](#power)) |
| J1 | Host I²C (SCL, SDA, IRQ), card enable, 1V8, GND |
| J2 | FE0 AFE SPI, pulser ENSER for both frontends, ~SYS_RESET, 1V8, GND |
| J3 | System reset input |
| J8 | Six spare HDA I/Os, 1V8, GND |
| J11_F0, J11_F1 | TGC expansion SPI, AFE ~SYNC, 3V3SB, 1V8, GND |
| J7_F0, J7_F1 | LVDS buffer enable pull-up (EN_BUF) |
| J4, J5 | FPGA reference clock P/N (U.FL) |
| J6 | FPGA SYSREF (U.FL) |
| J7, J9 | FE0 AFE SYSREF P/N (U.FL) |
| J10, J11 | FE0 ADC clock P/N (U.FL) |
| J15, J30 | Raspberry Pi CSI-2 camera connectors (15-pin FFC) |
| J26, J31 | Camera control (IO0, IO1, SCL, SDA, 3.3 V, GND) |
| J27, J28 | Camera CSI-2 lane test headers |

### Power

The board has no regulators. J16 connects the interposer rails 3V3SB (pins 1, 3) and 1V8 (pins 5, 7, 9) to supply pins of J14. On the MAGIE baseboard V2.1 the matching J18 supply pins (DVDD_3V3, DVDD_HDA, DVDD_HPA) are not connected, so supply 3.3 V and 1.8 V externally through J16.

> **ESD.** The frontend sockets and the headers have no ESD protection. Take ESD precautions when you handle the board.

## Known issues

- **Baseboard I/O voltage.** The interposer uses 1.8 V I/O on both HDA and HPA. On the MAGIE baseboard V2.1, HPA (bank 66) runs at 1.2 V and HDA (bank 45) at 2.5 V. The baseboard needs a modification to run both banks at 1.8 V. That modification is not part of this repository and has not been validated.
- **Shared card enable.** FE0 and FE1 share `EN_CARD_GBL`; they can only be enabled together. The expander pin P6 is not used.
- **FE1 is pulser-only.** FE1 has no AFE SPI, ADC clock, SYSREF or JESD204B connection.

## Repository layout

```text
pulser_interposer/
├── MAGIE_pulser_interposer.kicad_pro   # KiCad project (root)
├── MAGIE_pulser_interposer.kicad_sch   # top level: frontend slots, I2C switch, clock U.FLs, headers
├── MAGIE_pulser_interposer.kicad_pcb   # PCB layout
├── MAGIE_pulser_interposer.kicad_dru   # custom design rules
├── CHANGELOG.md                        # revision history
├── fabrication-toolkit-options.json    # KiCad Fabrication Toolkit settings
└── hw/
    ├── magie_interface.kicad_sch       # baseboard connector J14, camera connectors and links
    ├── frontend_slot.kicad_sch         # one frontend slot (instantiated 2×: FE0, FE1)
    └── jobset.kicad_jobset             # manufacturing-output jobs
```

## Opening the design

Open `MAGIE_pulser_interposer.kicad_pro` with **KiCad 10.0**. The schematic and PCB contain embedded copies of all symbols and footprints, so you can view and check the design without extra libraries.

> **Library dependency.** The symbols and custom footprints come from the [`dz_parts`](https://gitlab.ethz.ch/kicad/dz_parts) KiCad library (with symbols from its `#dzdb` database library). See the [top-level README](../../README.md#opening-the-designs) for the setup. Without it, KiCad reports missing-library warnings in ERC/DRC, and you cannot update symbols or footprints from their libraries.

## Manufacturing outputs

To generate the manufacturing outputs, run this from this folder:

```bash
kicad-cli jobset run -f hw/jobset.kicad_jobset MAGIE_pulser_interposer.kicad_pro
```

The outputs are written to `generated/`. Refill all zones in KiCad before generating outputs for production.

## Contributors

- Federico Villani: board design

## License

See the [top-level README](../../README.md#license).

| Content | License |
|---|---|
| Hardware design files | [Solderpad Hardware License v0.51](../../LICENSES/SHL-0.51.txt) (`SHL-0.51`) |
| Documentation and images  | [Creative Commons Attribution 4.0](../../LICENSES/CC-BY-4.0.txt) (`CC-BY-4.0`) |
