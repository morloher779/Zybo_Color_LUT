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


Voraussetzungen & Projekt-Wiederherstellung
Toolchain: Xilinx Vivado & Vitis 2020.2
Abhängigkeiten: Digilent vivado-library (dvi2rgb, rgb2dvi) und Zybo Z7-20 Board-Files.
Wichtig – EDID-Patch: Vor der Synthese in vivado-library/ip/dvi2rgb/src/dgl_1080p_cea.data Zeile 127 auf 00000000 und Zeile 128 auf 11011111 setzen, damit Kameras reines 8-Bit RGB (DVI) statt YCbCr ausgeben. Bei Änderungen ggf. OOC-Run design_1_dvi2rgb_0_0_synth_1 zurücksetzen.
Schnellstart
Neues Vivado-Projekt für das Zybo Z7-20 anlegen, vivado-library als IP-Repo einbinden und video_passthrough.vhd sowie .xdc hinzufügen.
In der Vivado Tcl-Konsole source srcs/bd/design_1.tcl ausführen, HDL-Wrapper erstellen, Bitstream generieren und .xsa (inkl. Bitstream) exportieren.
In Vitis ein Platform Project aus der .xsa und ein Empty Application (C) Projekt mit sw/src/main.c anlegen.
Hardware-Setup: Zybo per 5V-Netzteil (JP6 = WALL) betreiben, SW0 = 0 stellen (für Software-Steuerung), erst Bitstream flashen und danach HDMI-Quelle (1080p50, 8-Bit) einschalten.
UART-Steuerung (115200 Baud, 8N1)
Taste
Funktion
+ / -
Belichtung (Exposure / Gain) ±5 %
S / s
Sättigung ±10 %
w / k
Weißabgleich (wärmer / kälter)
B / b
Helligkeit / Lift (RGB-Offset) ±5
g / l
Grading / V-Log-LUT Ein/Aus (SW0 überschreibt g)
1–4, 0
Presets: Rec.709, S/W, Cinematic Warm, Sepia, Reset




---

### 2. Struktur & Leitfaden für das LaTeX-Dokument

Damit ein nachfolgender Student sich sofort zurechtfindet, empfiehlt sich eine klare Gliederung in **6 kompakte Kapitel** (ca. 10–15 Seiten inkl. Abbildungen und Tabellen):

1. **Einleitung & Zielsetzung**
   * Problemstellung (flaches V-Log-Material live am Monitor bewerten/graden) und Zielsystem (Zybo Z7-20, 1080p50 Echtzeit).
   * Kurze Systemübersicht mit einem **Blockschaltbild** (Kamera → HDMI RX → FPGA-Pipeline ↔ Zynq-PS/UART → HDMI TX → Monitor).
2. **Hardware-Architektur (Vivado Block Design)**
   * **Abbildung:** Exportiertes Block Design (`design_1.pdf` aus Vivado via *File → Print Diagram* oder als Vektorgrafik).
   * Beschreibung der Videokette (`dvi2rgb` → `v_vid_in_axi4s` → `video_passthrough` → `v_axi4s_vid_out` → `rgb2dvi`).
   * **Taktdomänen & Reset:** 200 MHz `RefClk` (`clk_wiz_0`), 148,5 MHz `PixelClk` (aus `dvi2rgb_0`), Zynq `FCLK_CLK0` für AXI-Lite.
   * **Wichtige Besonderheiten:** Digilent **RBG-Kanalreihenfolge** (`[23:16]=R, [15:8]=B, [7:0]=G`) und der **EDID-Patch** (`dgl_1080p_cea.data`) inklusive Begründung (DVI 8-Bit RGB vs. YCbCr/10-Bit).
3. **VHDL-Design: `video_passthrough.vhd`**
   * **Abbildung:** Datenfluss-Diagramm der **3-stufigen Pipeline** (Stufe 0: 1D-LUT → Stufe 1: 9× DSP48-Multiplikation → Stufe 2: Summation, Q8-Skalierung, Offset, Clamping, Bypass-Mux).
   * Erklärung der **Clock-Domain-Crossing / Frame-Sync-Logik** (AXI-Schattenregister → Übernahme bei `s_axis_tuser = '1'` gegen Tearing).
   * **Tabelle:** Vollständige **AXI4-Lite Register-Map** (`0x00` bis `0x30`, Datentypen, Wertebereiche, Default-Werte).
4. **Software-Architektur (Vitis C-Applikation)**
   * Aufbau von `main.c`: Umrechnung der Nutzerparameter (Exposure, Saturation nach Rec.709-Luma, Weißabgleich, Lift) in die 3×3-Q8-Matrix.
   * Übersicht der Presets und UART-Steuerung (gerne mit einem Screenshot deines Vitis-Terminals).
5. **Ergebnisse, Ressourcen & Inbetriebnahme**
   * **Tabelle:** Ressourcenverbrauch aus Vivado (*Utilization Report*: LUT, FF, BRAM, DSP48) sowie Timing-Werte (`148,5 MHz`, `WNS`, Latenz).
   * **Bilder:** Vorher/Nachher-Vergleich vom Monitor (V-Log vs. Rec.709 / Grading-Preset).
   * **Checkliste Inbetriebnahme & Troubleshooting:** Netzteil-Jumper `JP6 = WALL`, Einschaltreihenfolge für EDID-Handshake, `SW0`-Priorität, OOC-Reset bei EDID-Änderungen.
6. **Ausblick & Weiterarbeit**
   * Konkrete Anknüpfungspunkte für den nächsten Studenten: Dynamisch ladbare 1D-LUT über BRAM/AXI-Lite, 3D-LUT-Interpolation, Split-Screen-Vergleichsmodus, Standalone-Boot über SD-Karte (`BOOT.bin`).

---

