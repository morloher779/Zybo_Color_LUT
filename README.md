# Zybo Z7-20 Real-Time Color-Grading Pipeline (1080p50)

Echtzeitfähige HDMI-Videopipeline (1080p50 @ 148,5 MHz) auf einem Digilent Zybo Z7-20 FPGA zur Konvertierung von Panasonic V-Log nach Rec.709 sowie Live-Color-Grading über AXI4-Lite und UART.

> **Ausführliche Dokumentation:** Siehe [`docs/Dokumentation.pdf`](docs/Dokumentation.pdf) (Architektur, Register-Map, Timing-Analyse und Hardware-Details).

## Features
* **1080p50 HDMI-Passthrough:** 3-stufige DSP48-Pipeline (`WNS > 1 ns`, Latenz: 3 Pixeltakte ≈ 20,2 ns).
* **V-Log → Rec.709:** 1D-LUT (256×8-Bit ROM) + 3×3-Farbmatrix (Q8-Festkomma) + 3× Lift/Offset.
* **Live-Steuerung (HW/SW-Co-Design):** Tearing-freie Parameterübernahme am Frame-Anfang (`s_axis_tuser`) über Zynq-PS (AXI4-Lite) und UART-Menü.

## Repository-Struktur
```text
├── srcs/
│   ├── bd/design_1.tcl                  # Vivado Block Design (Tcl-Export)
│   ├── sources_1/new/video_passthrough.vhd  # 1D-LUT, 3x3-Matrix & AXI-Lite Slave
│   └── constrs_1/new/                   # Pin- & Timing-Constraints (.xdc)
├── sw/
│   └── src/main.c                       # Vitis C-Applikation (UART-Steuerung)
└── docs/                                # LaTeX-Dokumentation & PDF
