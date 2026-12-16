#import "@local/rtlfig:0.1.0": *

#schematic({
  let left = 25
  let som = 94
  let bridge = 160
  let connector = 215
  let power = 134
  let clocks = 102
  let fanout = 83
  let ethernet = 65
  let storage = 47
  let console = 29
  let status = 11
  let som-top = 111
  let som-height = 106

  note((0, 160), "MAGIE baseboard system diagram", anchor: "west", pad: 0,
    size: 18pt, weight: "bold")
  note((0, 154), "KiCad schematic · revision 2.1", anchor: "west", pad: 0, size: 8pt)

  section("Power and clocks", {
    put("dc", block(46, 12, title: "J9 · 12 V DC input", sub: "Barrel jack",
      ports: (("out", "east", 6),)), at: (left, power))
    put("power", block(50, 14, title: "Power supplies", kind: "interconnect",
      sub: ("U8 buck · PS/PL regulators · J10/J11", "SW4 buck enable · U11/U13 I²C monitor"),
      ports: (("dc", "west", 7), ("rails", "south", 12), ("control", "south", 38))),
      at: (som, power))
    put("clocks", block(50, 14, title: "SOM reference clocks",
      sub: ("Y1 · 156.25 MHz to GTH", "Y2 · 125 MHz to GTR", "Y3 · 25 MHz to HPB"),
      ports: (("out", "east", 7),)), at: (left, clocks))
    wire("dc.out", "power.dc")
  })

  section("Kria K26 SOM", {
    put("k26", block(48, som-height, title: "AMD Kria K26 SOM", kind: "core",
      sub: ("J3 / J4 board connectors", "Processing system (PS)", "Programmable logic (PL)"), ports: (
        ("rails", "north", 11), ("power-control", "north", 37),
        ("clocks", "west", som-top - clocks), ("fanout", "west", som-top - fanout),
        ("spare", "west", som-top - ethernet), ("boot", "west", som-top - storage),
        ("jtag", "west", som-top - console), ("sfp", "east", som-top - fanout),
        ("gem", "east", som-top - ethernet), ("sd", "east", som-top - storage),
        ("uart", "east", som-top - console), ("status", "east", som-top - status),
      )), at: (som, som-top - som-height / 2))
    wire("power.rails", "k26.rails", arrow: true)
    wire("power.control", "k26.power-control", both: true)
    note((81, 118), "SOM_5V0 + VCCO rails", anchor: "east", size: 7pt)
    note((107, 120), "PS/PL VCCOEN", anchor: "west", size: 7pt)
    note((107, 116), "I²C telemetry", anchor: "west", size: 7pt)
    wire("clocks.out", "k26.clocks", arrow: true)
  })

  section("Sensor fan-out and control", {
    put("fanout", block(50, 12, title: "J18 · Sensor fan-out", kind: "peripheral",
      sub: "240-pin SEAF · raw 12 V feed", ports: (("io", "east", 6),)), at: (left, fanout))
    put("spare", block(50, 12, title: "Spare I/O headers",
      sub: ("J15 · HPB + B_POT signals", "J17 · HDB"), ports: (("io", "east", 6),)), at: (left, ethernet))
    put("boot", block(50, 12, title: "Boot and reset controls",
      sub: ("SW2 boot mode · SW3 FWUEN", "SW1 reset via U1 supervisor"),
      ports: (("control", "east", 6),)), at: (left, storage))
    put("jtag", block(50, 12, title: "J2 · JTAG", sub: "14-pin debug header",
      ports: (("jtag", "east", 6),)), at: (left, console))

    wire("fanout.io", "k26.fanout", kind: "bus", both: true)
    note((60, fanout), "HPA / HDA", anchor: "south", size: 7pt)
    wire("spare.io", "k26.spare", kind: "vec", both: true)
    wire("boot.control", "k26.boot", arrow: true)
    wire("jtag.jtag", "k26.jtag", kind: "vec", both: true)
  })

  section("Ethernet, storage and console", {
    put("sfp", block(36, 12, title: "J5 · SFP+", sub: "10 Gigabit Ethernet", kind: "peripheral",
      ports: (("io", "west", 6),)), at: (connector, fanout))
    wire("k26.sfp", "sfp.io", kind: "bus", both: true)
    note((158, fanout), "GTH TX/RX · HDB sideband", anchor: "south", size: 8pt)

    put("phy", block(36, 12, title: "U4 · Gigabit PHY", sub: ("DP83867", "Y4 · 25 MHz"),
      ports: (("sgmii", "west", 6), ("mdi", "east", 6))), at: (bridge, ethernet))
    put("rj45", block(36, 12, title: "J6 · RJ45", sub: "1 GbE · integrated magnetics",
      ports: (("mdi", "west", 6),)), at: (connector, ethernet))
    wire("k26.gem", "phy.sgmii", kind: "vec", both: true)
    note((130, ethernet), "SGMII + MDIO", anchor: "south", size: 7pt)
    wire("phy.mdi", "rj45.mdi", kind: "vec", both: true)
    note((187, ethernet), "MDI", anchor: "south", size: 7pt)

    put("sd-shift", block(36, 12, title: "U5 · SD translator", sub: "NVT4858",
      ports: (("som", "west", 6), ("card", "east", 6))), at: (bridge, storage))
    put("sd", block(36, 12, title: "J8 · microSD", sub: "Boot and storage",
      ports: (("bus", "west", 6),)), at: (connector, storage))
    wire("k26.sd", "sd-shift.som", kind: "vec", both: true)
    note((130, storage), "SD bus", anchor: "south", size: 7pt)
    wire("sd-shift.card", "sd.bus", kind: "vec", both: true)

    put("uart", block(36, 12, title: "USB–UART bridge", sub: ("U3 FT234XD", "U2 level translator"),
      ports: (("uart", "west", 6), ("usb", "east", 6))), at: (bridge, console))
    put("usb", block(36, 12, title: "J7 · USB-C", sub: "UART console · USB VBUS",
      ports: (("usb", "west", 6),)), at: (connector, console))
    wire("k26.uart", "uart.uart", kind: "vec", both: true)
    note((130, console), "UART", anchor: "south", size: 7pt)
    wire("uart.usb", "usb.usb", kind: "vec", both: true)
    note((187, console), "USB D±", anchor: "south", size: 7pt)
  })

  section("Fan and indicators", {
    put("status", block(64, 12, title: "Fan and status indicators",
      sub: ("J1 · 12 V fan via Q1", "D2–D9 · status LEDs"),
      ports: (("control", "west", 6),)), at: (174, status))
    wire("k26.status", "status.control", kind: "vec", arrow: true)
  })
})
