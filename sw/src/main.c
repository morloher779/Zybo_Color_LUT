#include <stdio.h>
#include "xil_printf.h"
#include "xil_io.h"
#include "xparameters.h"

// Falls in xparameters.h vorhanden, wird die Adresse automatisch übernommen.
// Sonst hier die Basisadresse aus dem Vivado Address Editor eintragen:
#ifdef XPAR_VIDEO_PASSTHROUGH_1_BASEADDR
    #define LUT_BASEADDR XPAR_VIDEO_PASSTHROUGH_1_BASEADDR
#else
    #define LUT_BASEADDR 0x43C00000
#endif

// Register-Offsets (entsprechend video_passthrough.vhd)
#define REG_CTRL   0x00
#define REG_C_RR   0x04
#define REG_C_RG   0x08
#define REG_C_RB   0x0C
#define REG_C_GR   0x10
#define REG_C_GG   0x14
#define REG_C_GB   0x18
#define REG_C_BR   0x1C
#define REG_C_BG   0x20
#define REG_C_BB   0x24
#define REG_OFF_R  0x28
#define REG_OFF_G  0x2C
#define REG_OFF_B  0x30

extern char inbyte(void);

// Grading-Parameter
static int   en_grading = 1;     // Bit 0: Software-Enable (ODER mit SW0)
static int   en_lut     = 1;     // Bit 1: V-Log 1D-LUT Ein/Aus
static float exposure   = 1.00f; // Gain (0.50 .. 2.00)
static float saturation = 1.35f; // Sättigung (0.00 = S/W, 1.00 = neutral, 1.35 = Rec.709 Boost)
static float wb_temp    = 0.00f; // Weißabgleich (-0.30 kalt .. +0.30 warm)
static int   lift_r     = 0;     // Offset / Helligkeit (-100 .. +100)
static int   lift_g     = 0;
static int   lift_b     = 0;

static int clamp_int(int val, int min_v, int max_v) {
    if (val < min_v) return min_v;
    if (val > max_v) return max_v;
    return val;
}

static void write_matrix(float rr, float rg, float rb,
                         float gr, float gg, float gb,
                         float br, float bg, float bb) {
    Xil_Out32(LUT_BASEADDR + REG_CTRL,  (en_lut << 1) | (en_grading & 1));
    Xil_Out32(LUT_BASEADDR + REG_C_RR,  clamp_int((int)(rr * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_C_RG,  clamp_int((int)(rg * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_C_RB,  clamp_int((int)(rb * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_C_GR,  clamp_int((int)(gr * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_C_GG,  clamp_int((int)(gg * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_C_GB,  clamp_int((int)(gb * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_C_BR,  clamp_int((int)(br * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_C_BG,  clamp_int((int)(bg * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_C_BB,  clamp_int((int)(bb * 256.0f), -2048, 2047));
    Xil_Out32(LUT_BASEADDR + REG_OFF_R, clamp_int(lift_r, -256, 255));
    Xil_Out32(LUT_BASEADDR + REG_OFF_G, clamp_int(lift_g, -256, 255));
    Xil_Out32(LUT_BASEADDR + REG_OFF_B, clamp_int(lift_b, -256, 255));
}

// Berechnet 3x3-Matrix aus Exposure, Saturation (Rec.709 Luma) und Weißabgleich
static void apply_grading(void) {
    const float lr = 0.2126f, lg = 0.7152f, lb = 0.0722f;
    float s = saturation;
    float r_gain = exposure * (1.0f + wb_temp);
    float g_gain = exposure;
    float b_gain = exposure * (1.0f - wb_temp);

    float rr = ((1.0f - s) * lr + s) * r_gain;
    float rg = ((1.0f - s) * lg)     * r_gain;
    float rb = ((1.0f - s) * lb)     * r_gain;

    float gr = ((1.0f - s) * lr)     * g_gain;
    float gg = ((1.0f - s) * lg + s) * g_gain;
    float gb = ((1.0f - s) * lb)     * g_gain;

    float br = ((1.0f - s) * lr)     * b_gain;
    float bg = ((1.0f - s) * lg)     * b_gain;
    float bb = ((1.0f - s) * lb + s) * b_gain;

    write_matrix(rr, rg, rb, gr, gg, gb, br, bg, bb);
}

static int to_pct(float val) {
	    return (int)(val * 100.0f + (val >= 0.0f ? 0.5f : -0.5f));
}

static void print_status(void) {
    xil_printf("\r\n--- Zybo Color-Grading Lite (Base: 0x%08X) ---\r\n", LUT_BASEADDR);
    xil_printf("Grading: %s | V-Log LUT: %s\r\n",
               en_grading ? "ON " : "OFF", en_lut ? "ON " : "OFF");
    xil_printf("Exp: %d%% | Sat: %d%% | Temp: %d | Lift RGB: (%d, %d, %d)\r\n",
               to_pct(exposure), to_pct(saturation), to_pct(wb_temp),
               lift_r, lift_g, lift_b);
    xil_printf("[+/-] Exposure | [s/S] Sat | [w/k] Warm/Kalt | [b/B] Lift\r\n");
    xil_printf("[g] Grading On/Off | [l] V-Log LUT On/Off\r\n");
    xil_printf("[1] Rec.709 | [2] S/W | [3] Cinematic Warm | [4] Sepia | [0] Reset\r\n> ");
}

int main(void) {
    apply_grading();
    print_status();

    while (1) {
        char c = inbyte();
        switch (c) {
            case '+': exposure += 0.05f; apply_grading(); break;
            case '-': exposure -= 0.05f; if (exposure < 0.1f) exposure = 0.1f; apply_grading(); break;
            case 'S': saturation += 0.10f; apply_grading(); break;
            case 's': saturation -= 0.10f; if (saturation < 0.0f) saturation = 0.0f; apply_grading(); break;
            case 'w': wb_temp += 0.05f; apply_grading(); break;
            case 'k': wb_temp -= 0.05f; apply_grading(); break;
            case 'B': lift_r += 5; lift_g += 5; lift_b += 5; apply_grading(); break;
            case 'b': lift_r -= 5; lift_g -= 5; lift_b -= 5; apply_grading(); break;
            case 'g': en_grading = !en_grading; apply_grading(); break;
            case 'l': en_lut = !en_lut; apply_grading(); break;

            // Presets
            case '1': // Rec.709 Standard
            case '0':
                en_grading = 1; en_lut = 1;
                exposure = 1.00f; saturation = 1.35f; wb_temp = 0.00f;
                lift_r = 0; lift_g = 0; lift_b = 0;
                apply_grading();
                break;
            case '2': // Kontrastreiches Schwarz-Weiß
                en_grading = 1; en_lut = 1;
                exposure = 1.05f; saturation = 0.00f; wb_temp = 0.00f;
                lift_r = -5; lift_g = -5; lift_b = -5;
                apply_grading();
                break;
            case '3': // Cinematic Warm (Teal-Schatten, warme Lichter)
                en_grading = 1; en_lut = 1;
                exposure = 1.05f; saturation = 1.25f; wb_temp = 0.12f;
                lift_r = -6; lift_g = 2; lift_b = 8;
                apply_grading();
                break;
            case '4': // Sepia
                en_grading = 1; en_lut = 1;
                lift_r = 0; lift_g = 0; lift_b = 0;
                write_matrix(0.393f, 0.769f, 0.189f,
                             0.349f, 0.686f, 0.168f,
                             0.272f, 0.534f, 0.131f);
                break;
            default:
                continue;
        }
        print_status();
    }
    return 0;
}
