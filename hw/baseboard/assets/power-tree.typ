#import "@local/rtlfig:0.1.0": *

#let stage(id, at, w, h, title, sub, kind: none, source: false, load: false) = {
  let west = if source { () } else { (("in", "west", h / 2),) }
  let east = if load { () } else { (("out", "east", h / 2),) }
  put(id, block(w, h, title: title, sub: sub, kind: kind, ports: west + east), at: at)
}

#schematic({
  let input-row = 109
  let som-row = 94
  let ps-3v3-row = 79
  let ps-1v8-row = 65
  let pl-1v8-row = 51
  let eth-row = 37
  let pl-3v3-row = 23
  let pl-2v5-row = 9
  let pl-1v2-row = -5
  let usb-row = 27
  let raw-bus = 29
  let main-bus = 104
  let domain-bus = 136
  let buck-column = 155
  let bridge-column = 182
  let load-column = 248

  note((0, 144), "MAGIE baseboard power tree", anchor: "west", pad: 0,
    size: 18pt, weight: "bold")
  note((0, 138), "KiCad schematic · revision 2.1", anchor: "west", pad: 0, size: 8pt)

  section("12 V input and 5 V conversion", {
    stage("jack", (12, input-row), 24, 10, "J9 · 12 V DC", "12V0_IN", source: true)
    stage("raw-loads", (60, 125), 48, 12, "12 V distribution",
      ("J1 fan via FB1 · J18 fan-out", "J15/J17 headers · U43 switch indicator"), load: true)
    stage("main-buck", (51, input-row), 30, 12, "U8 · MAX20008AFO",
      ("5 V buck · 5V0_DEBUG", "SW4 controls EN_5V"), kind: "interconnect")
    stage("j10-main", (84, input-row), 18, 10, "J10", "pins 1–2", kind: "background")

    wire("jack.out", "main-buck.in")
    wire((raw-bus, input-row), (raw-bus, 125), "raw-loads.in")
    dot((raw-bus, input-row))
    wire("main-buck.out", "j10-main.in")
  })

  section("5 V distribution and current sensing", {
    stage("main-loads", (153, input-row), 56, 12, "5 V · 5V0_IN",
      ("J15/J17 headers · U1 reset supervisor", "U11 I²C buffer · U13 current monitor"), load: true)
    stage("som-shunt", (117, som-row), 16, 10, "R112", "SOM_5V0")
    stage("som-load", (155, som-row), 42, 10, "5 V · Kria K26 SOM", "J3 main power", load: true)
    stage("ps-shunt", (117, ps-3v3-row), 16, 10, "R115", "PS_5V0")
    stage("pl-shunt", (117, pl-2v5-row), 16, 10, "R120", "PL_5V0")

    wire("j10-main.out", "main-loads.in")
    wire((main-bus, input-row), (main-bus, pl-2v5-row), "pl-shunt.in")
    wire((main-bus, som-row), "som-shunt.in")
    wire((main-bus, ps-3v3-row), "ps-shunt.in")
    wire("som-shunt.out", "som-load.in")
    for row in (input-row, som-row, ps-3v3-row) { dot((main-bus, row)) }
  })

  section("PS and PL converters", {
    let rails = (
      (ps-3v3-row, "U10", "J10", "5–6", "3.3 V · PS_3V3",
        "J8 microSD · U5 SD translator"),
      (ps-1v8-row, "U7", "J10", "7–8", "1.8 V · PS_1V8",
        ("U4 PHY I/O · U5 SD · J2 JTAG", "U2 UART (VL) · U11 I²C buffer")),
      (pl-3v3-row, "U12", "J11", "3–4", "3.3 V · PL_3V3",
        ("J4 SOM I/O · J17 · LEDs · Y1/Y2", "J5 SFP+ via FB3/FB4 (VCCR/VCCT)")),
      (pl-2v5-row, "U9", "J11", "5–6", "2.5 V · PL_2V5",
        ("J3 SOM I/O · U4 PHY analog", "Y3/Y4 clocks · J6 RJ45 LEDs")),
      (pl-1v2-row, "U6", "J11", "7–8", "1.2 V · PL_1V2", "J3 SOM I/O"),
    )
    for (row, ref, header, pins, rail, loads) in rails {
      let bridge = ref + "-bridge"
      let load = ref + "-load"
      stage(ref, (buck-column, row), 24, 10, ref, "MPM3632CGQV", kind: "interconnect")
      stage(bridge, (bridge-column, row), 18, 10, header, "pins " + pins, kind: "background")
      stage(load, (load-column, row), 46, 10, rail, loads, load: true)
      wire(ref + ".out", bridge + ".in")
      wire(bridge + ".out", load + ".in")
    }

    wire("ps-shunt.out", "U10.in")
    wire((domain-bus, ps-3v3-row), (domain-bus, ps-1v8-row), "U7.in")
    dot((domain-bus, ps-3v3-row))
    wire("pl-shunt.out", "U9.in")
    wire("U12.in", (domain-bus, pl-3v3-row), (domain-bus, pl-1v2-row), "U6.in")
    dot((domain-bus, pl-2v5-row))
  })

  section("Rails derived from PS 1.8 V", {
    let ps-1v8-tap = 196
    stage("fb6", (210, pl-1v8-row), 24, 10, "FB6", "Ferrite bead")
    stage("pl-1v8-load", (load-column, pl-1v8-row), 46, 10,
      "1.8 V · PL_1V8", "J4 SOM I/O · J15 spare I/O", load: true)
    stage("phy-ldo", (210, eth-row), 24, 10, "U14 · LDO", "TPS7A9401", kind: "interconnect")
    stage("phy-core", (load-column, eth-row), 46, 10,
      "1.0 V · VDD_ETH_1V", "U4 DP83867 core via JP2", load: true)

    wire((ps-1v8-tap, ps-1v8-row), (ps-1v8-tap, eth-row), "phy-ldo.in")
    wire((ps-1v8-tap, pl-1v8-row), "fb6.in")
    dot((ps-1v8-tap, ps-1v8-row))
    dot((ps-1v8-tap, pl-1v8-row))
    wire("fb6.out", "pl-1v8-load.in")
    wire("phy-ldo.out", "phy-core.in")
  })

  section("Enable and monitoring notes", {
    note((0, 84), "Enable and monitoring", anchor: "west", pad: 0, size: 10pt, weight: "bold")
    note((0, 78), "Raw 12 V stays present with SW4 off.", anchor: "west", pad: 0, size: 8pt)
    note((0, 72), "SOM VCCOEN signals enable the PS and PL bucks.", anchor: "west", pad: 0, size: 8pt)
    note((0, 68), "TP7 and TP8 access the PS and PL enables, respectively.", anchor: "west", pad: 0, size: 8pt)
    note((0, 62), "U13 INA3221 reads the three 2 mΩ 5 V shunts.", anchor: "west", pad: 0, size: 8pt)
    note((0, 58), "U1 MAX6710 uses the PS and PL power-good signals for reset.", anchor: "west", pad: 0, size: 8pt)
    note((0, 52), "The labeled J10 and J11 pin pairs are shown bridged.", anchor: "west", pad: 0, size: 8pt)
  })

  section("USB console supply", {
    note((0, 38), "USB console supply", anchor: "west", pad: 0, size: 10pt, weight: "bold")
    stage("usb", (12, usb-row), 24, 10, "J7 · USB-C", "5 V VBUS", source: true)
    stage("usb-uart", (46, usb-row), 24, 10, "U3 · FT234XD", "USB UART + LDO", kind: "interconnect")
    stage("usb-load", (80, usb-row), 36, 10, "3.3 V · 3V3FTDI",
      "U3 VCCIO · U2 UART (VCC)", load: true)

    wire("usb.out", "usb-uart.in")
    note((29, usb-row), "FB5", anchor: "south")
    wire("usb-uart.out", "usb-load.in")
  })
})
