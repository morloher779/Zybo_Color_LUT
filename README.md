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

```
## Voraussetzungen & Projekt-Wiederherstellung
* **Toolchain:** Xilinx Vivado & Vitis 2020.2
* **Abhängigkeiten:** Digilent vivado-library (dvi2rgb, rgb2dvi) und Zybo Z7-20 Board-Files.
* **Wichtig – EDID-Patch:** Vor der Synthese in vivado-library/ip/dvi2rgb/src/dgl_1080p_cea.data Zeile 127 auf 00000000 und Zeile 128 auf 11011111 setzen, damit Kameras reines 8-Bit RGB (DVI) statt YCbCr ausgeben. Bei Änderungen ggf. OOC-Run design_1_dvi2rgb_0_0_synth_1 zurücksetzen.

## Schnellstart
1. Neues Vivado-Projekt für das Zybo Z7-20 anlegen, vivado-library als IP-Repo einbinden und video_passthrough.vhd sowie .xdc hinzufügen.
2. In der Vivado Tcl-Konsole source srcs/bd/design_1.tcl ausführen, HDL-Wrapper erstellen, Bitstream generieren und .xsa (inkl. Bitstream) exportieren.
3. In Vitis ein Platform Project aus der .xsa und ein Empty Application (C) Projekt mit sw/src/main.c anlegen.
4. Hardware-Setup: Zybo per 5V-Netzteil (JP6 = WALL) betreiben, SW0 = 0 stellen (für Software-Steuerung), erst Bitstream flashen und danach HDMI-Quelle (1080p50, 8-Bit) einschalten.
## UART-Steuerung (115200 Baud, 8N1)
| Taste | Funktion |
| --- | --- |
| + / - | Belichtung (Exposure / Gain) ±5 % 
| S / s | Sättigung ±10 %
| w / k | Weißabgleich (wärmer / kälter)
| B / b | Helligkeit / Lift (RGB-Offset) ±5
| g / l | Grading / V-Log-LUT Ein/Aus (SW0 überschreibt g)
| 1–4, 0 | Presets: Rec.709, S/W, Cinematic Warm, Sepia, Reset

