----------------------------------------------------------------------------------
-- Company: 
-- Engineer: Nico Morloher
-- 
-- Create Date: 11/11/2026 12:04:12 PM
-- Design Name: 
-- Module Name: video_passthrough - Behavioral
-- Project Name: Zybo_Color_LUT
-- Target Devices: Zybo Z7-20
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity video_passthrough is
    Port (
        -- Videotakt (148,5 MHz PixelClk)
        aclk           : in  STD_LOGIC;
        aresetn        : in  STD_LOGIC;
        sw0            : in  STD_LOGIC;

        -- AXI4-Stream Slave (von v_vid_in_axi4s)
        s_axis_tdata   : in  STD_LOGIC_VECTOR(23 downto 0);
        s_axis_tvalid  : in  STD_LOGIC;
        s_axis_tready  : out STD_LOGIC;
        s_axis_tlast   : in  STD_LOGIC;
        s_axis_tuser   : in  STD_LOGIC;

        -- AXI4-Stream Master (zu v_axi4s_vid_out)
        m_axis_tdata   : out STD_LOGIC_VECTOR(23 downto 0);
        m_axis_tvalid  : out STD_LOGIC;
        m_axis_tready  : in  STD_LOGIC;
        m_axis_tlast   : out STD_LOGIC;
        m_axis_tuser   : out STD_LOGIC;

        -- AXI4-Lite Slave (von Zynq PS M_AXI_GP0)
        s_axi_aclk     : in  STD_LOGIC;
        s_axi_aresetn  : in  STD_LOGIC;
        s_axi_awaddr   : in  STD_LOGIC_VECTOR(5 downto 0);
        s_axi_awprot   : in  STD_LOGIC_VECTOR(2 downto 0);
        s_axi_awvalid  : in  STD_LOGIC;
        s_axi_awready  : out STD_LOGIC;
        s_axi_wdata    : in  STD_LOGIC_VECTOR(31 downto 0);
        s_axi_wstrb    : in  STD_LOGIC_VECTOR(3 downto 0);
        s_axi_wvalid   : in  STD_LOGIC;
        s_axi_wready   : out STD_LOGIC;
        s_axi_bresp    : out STD_LOGIC_VECTOR(1 downto 0);
        s_axi_bvalid   : out STD_LOGIC;
        s_axi_bready   : in  STD_LOGIC;
        s_axi_araddr   : in  STD_LOGIC_VECTOR(5 downto 0);
        s_axi_arprot   : in  STD_LOGIC_VECTOR(2 downto 0);
        s_axi_arvalid  : in  STD_LOGIC;
        s_axi_arready  : out STD_LOGIC;
        s_axi_rdata    : out STD_LOGIC_VECTOR(31 downto 0);
        s_axi_rresp    : out STD_LOGIC_VECTOR(1 downto 0);
        s_axi_rvalid   : out STD_LOGIC;
        s_axi_rready   : in  STD_LOGIC
    );
end video_passthrough;

architecture Behavioral of video_passthrough is

    -- Explizite Taktzuordnung für Vivado Block Design
    attribute X_INTERFACE_PARAMETER : string;
    attribute X_INTERFACE_PARAMETER of aclk : signal is "ASSOCIATED_BUSIF s_axis:m_axis, ASSOCIATED_RESET aresetn";
    attribute X_INTERFACE_PARAMETER of s_axi_aclk : signal is "ASSOCIATED_BUSIF s_axi, ASSOCIATED_RESET s_axi_aresetn";

    -- =========================================================================
    -- 1D-LUT: V-Log (8-Bit) -> Rec.709 Kontrastkurve
    -- =========================================================================
    type lut_t is array (0 to 255) of integer range 0 to 255;
    constant VLOG_LUT : lut_t := (
          0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,
          0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,
          1,   2,   3,   4,   5,   7,   8,  10,  11,  13,  15,  16,  18,  20,  22,  24,
         26,  28,  30,  32,  34,  36,  38,  40,  43,  45,  47,  50,  52,  54,  57,  59,
         62,  64,  67,  69,  72,  74,  77,  79,  82,  84,  87,  89,  92,  94,  97,  99,
        102, 104, 107, 109, 112, 114, 117, 119, 122, 124, 126, 129, 131, 134, 136, 138,
        141, 143, 145, 147, 150, 152, 154, 156, 158, 160, 162, 164, 166, 168, 170, 172,
        174, 176, 178, 180, 182, 183, 185, 187, 189, 190, 192, 194, 195, 197, 198, 200,
        201, 203, 204, 206, 207, 209, 210, 211, 213, 214, 215, 216, 218, 219, 220, 221,
        222, 223, 224, 225, 226, 227, 228, 229, 230, 231, 232, 233, 234, 235, 235, 236,
        237, 238, 238, 239, 240, 240, 241, 242, 242, 243, 243, 244, 244, 245, 245, 246,
        246, 247, 247, 248, 248, 248, 249, 249, 249, 250, 250, 250, 251, 251, 251, 252,
        252, 252, 252, 253, 253, 253, 253, 253, 254, 254, 254, 254, 254, 254, 255, 255,
        255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255,
        255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255,
        255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255
    );

    -- =========================================================================
    -- AXI4-Lite Schattenregister (s_axi_aclk Domäne)
    -- =========================================================================
    signal reg_ctrl : STD_LOGIC_VECTOR(31 downto 0) := x"00000002"; -- Bit1=LUT an, Bit0=Grading aus (SW0 aktiv)
    signal reg_c_rr : integer range -2048 to 2047 :=  346;
    signal reg_c_rg : integer range -2048 to 2047 :=  -45;
    signal reg_c_rb : integer range -2048 to 2047 :=  -45;
    signal reg_c_gr : integer range -2048 to 2047 :=  -45;
    signal reg_c_gg : integer range -2048 to 2047 :=  346;
    signal reg_c_gb : integer range -2048 to 2047 :=  -45;
    signal reg_c_br : integer range -2048 to 2047 :=  -45;
    signal reg_c_bg : integer range -2048 to 2047 :=  -45;
    signal reg_c_bb : integer range -2048 to 2047 :=  346;
    signal reg_off_r : integer range -256 to 255  :=    0;
    signal reg_off_g : integer range -256 to 255  :=    0;
    signal reg_off_b : integer range -256 to 255  :=    0;

    signal awready_i, wready_i, bvalid_i : STD_LOGIC := '0';
    signal arready_i, rvalid_i           : STD_LOGIC := '0';
    signal rdata_i                       : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');

    -- =========================================================================
    -- Aktive Videoregister (aclk Domäne, übernommen bei Start-of-Frame)
    -- =========================================================================
    signal act_en_grading : STD_LOGIC := '0';
    signal act_en_lut     : STD_LOGIC := '1';
    signal act_c_rr : integer range -2048 to 2047 :=  346;
    signal act_c_rg : integer range -2048 to 2047 :=  -45;
    signal act_c_rb : integer range -2048 to 2047 :=  -45;
    signal act_c_gr : integer range -2048 to 2047 :=  -45;
    signal act_c_gg : integer range -2048 to 2047 :=  346;
    signal act_c_gb : integer range -2048 to 2047 :=  -45;
    signal act_c_br : integer range -2048 to 2047 :=  -45;
    signal act_c_bg : integer range -2048 to 2047 :=  -45;
    signal act_c_bb : integer range -2048 to 2047 :=  346;
    signal act_off_r : integer range -256 to 255  :=    0;
    signal act_off_g : integer range -256 to 255  :=    0;
    signal act_off_b : integer range -256 to 255  :=    0;

    -- 2-FF Synchronizer für SW0
    signal sw0_sync1, sw0_sync2 : STD_LOGIC := '0';

    -- Pipeline-Stufe 0: 1D-LUT Ausgänge
    signal st0_r, st0_g, st0_b : integer range 0 to 255 := 0;
    signal st0_tdata           : STD_LOGIC_VECTOR(23 downto 0) := (others => '0');
    signal st0_tvalid          : STD_LOGIC := '0';
    signal st0_tlast           : STD_LOGIC := '0';
    signal st0_tuser           : STD_LOGIC := '0';

    -- Pipeline-Stufe 1: 9 Multiplikationen
    subtype prod_t is integer range -524288 to 524287;
    signal p_rr, p_rg, p_rb : prod_t := 0;
    signal p_gr, p_gg, p_gb : prod_t := 0;
    signal p_br, p_bg, p_bb : prod_t := 0;

    signal st1_tdata  : STD_LOGIC_VECTOR(23 downto 0) := (others => '0');
    signal st1_tvalid : STD_LOGIC := '0';
    signal st1_tlast  : STD_LOGIC := '0';
    signal st1_tuser  : STD_LOGIC := '0';

    -- Ausgangs-Handshake
    signal m_tvalid_int : STD_LOGIC := '0';
    signal s_tready_int : STD_LOGIC;

    -- Clamping auf 0..255
    function clamp_8bit(val : integer) return STD_LOGIC_VECTOR is
    begin
        if val < 0 then
            return std_logic_vector(to_unsigned(0, 8));
        elsif val > 255 then
            return std_logic_vector(to_unsigned(255, 8));
        else
            return std_logic_vector(to_unsigned(val, 8));
        end if;
    end function;

begin

    -- =========================================================================
    -- AXI4-Lite Slave Logik (s_axi_aclk)
    -- =========================================================================
    s_axi_awready <= awready_i;
    s_axi_wready  <= wready_i;
    s_axi_bresp   <= "00"; -- OKAY
    s_axi_bvalid  <= bvalid_i;
    s_axi_arready <= arready_i;
    s_axi_rdata   <= rdata_i;
    s_axi_rresp   <= "00"; -- OKAY
    s_axi_rvalid  <= rvalid_i;

    process(s_axi_aclk)
        variable waddr : integer range 0 to 15;
        variable raddr : integer range 0 to 15;
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                awready_i <= '0';
                wready_i  <= '0';
                bvalid_i  <= '0';
                arready_i <= '0';
                rvalid_i  <= '0';
                rdata_i   <= (others => '0');
                reg_ctrl  <= x"00000002";
                reg_c_rr  <=  346; reg_c_rg <=  -45; reg_c_rb <=  -45;
                reg_c_gr  <=  -45; reg_c_gg <=  346; reg_c_gb <=  -45;
                reg_c_br  <=  -45; reg_c_bg <=  -45; reg_c_bb <=  346;
                reg_off_r <=    0; reg_off_g <=   0; reg_off_b <=   0;
            else
                -- Schreibkanal (AW + W gemeinsam annehmen)
                if (awready_i = '0' and s_axi_awvalid = '1' and s_axi_wvalid = '1' and bvalid_i = '0') then
                    awready_i <= '1';
                    wready_i  <= '1';
                    bvalid_i  <= '1';
                    waddr     := to_integer(unsigned(s_axi_awaddr(5 downto 2)));
                    case waddr is
                        when 0  => reg_ctrl  <= s_axi_wdata;
                        when 1  => reg_c_rr  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 2  => reg_c_rg  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 3  => reg_c_rb  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 4  => reg_c_gr  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 5  => reg_c_gg  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 6  => reg_c_gb  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 7  => reg_c_br  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 8  => reg_c_bg  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 9  => reg_c_bb  <= to_integer(signed(s_axi_wdata(11 downto 0)));
                        when 10 => reg_off_r <= to_integer(signed(s_axi_wdata(8 downto 0)));
                        when 11 => reg_off_g <= to_integer(signed(s_axi_wdata(8 downto 0)));
                        when 12 => reg_off_b <= to_integer(signed(s_axi_wdata(8 downto 0)));
                        when others => null;
                    end case;
                else
                    awready_i <= '0';
                    wready_i  <= '0';
                    if (bvalid_i = '1' and s_axi_bready = '1') then
                        bvalid_i <= '0';
                    end if;
                end if;

                -- Lesekanal (AR -> R)
                if (arready_i = '0' and s_axi_arvalid = '1' and rvalid_i = '0') then
                    arready_i <= '1';
                    rvalid_i  <= '1';
                    raddr     := to_integer(unsigned(s_axi_araddr(5 downto 2)));
                    case raddr is
                        when 0  => rdata_i <= reg_ctrl;
                        when 1  => rdata_i <= std_logic_vector(to_signed(reg_c_rr, 32));
                        when 2  => rdata_i <= std_logic_vector(to_signed(reg_c_rg, 32));
                        when 3  => rdata_i <= std_logic_vector(to_signed(reg_c_rb, 32));
                        when 4  => rdata_i <= std_logic_vector(to_signed(reg_c_gr, 32));
                        when 5  => rdata_i <= std_logic_vector(to_signed(reg_c_gg, 32));
                        when 6  => rdata_i <= std_logic_vector(to_signed(reg_c_gb, 32));
                        when 7  => rdata_i <= std_logic_vector(to_signed(reg_c_br, 32));
                        when 8  => rdata_i <= std_logic_vector(to_signed(reg_c_bg, 32));
                        when 9  => rdata_i <= std_logic_vector(to_signed(reg_c_bb, 32));
                        when 10 => rdata_i <= std_logic_vector(to_signed(reg_off_r, 32));
                        when 11 => rdata_i <= std_logic_vector(to_signed(reg_off_g, 32));
                        when 12 => rdata_i <= std_logic_vector(to_signed(reg_off_b, 32));
                        when others => rdata_i <= (others => '0');
                    end case;
                else
                    arready_i <= '0';
                    if (rvalid_i = '1' and s_axi_rready = '1') then
                        rvalid_i <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- =========================================================================
    -- Video-Pipeline (148,5 MHz aclk)
    -- =========================================================================
    s_tready_int  <= m_axis_tready or (not m_tvalid_int);
    s_axis_tready <= s_tready_int;
    m_axis_tvalid <= m_tvalid_int;

    process(aclk)
        variable r_idx, g_idx, b_idx : integer range 0 to 255;
        variable r_sum, g_sum, b_sum : integer range -2097152 to 2097151;
        variable r_out, g_out, b_out : STD_LOGIC_VECTOR(7 downto 0);
    begin
        if rising_edge(aclk) then
            sw0_sync1 <= sw0;
            sw0_sync2 <= sw0_sync1;

            if aresetn = '0' then
                st0_tvalid     <= '0';
                st0_tlast      <= '0';
                st0_tuser      <= '0';
                st0_tdata      <= (others => '0');
                st1_tvalid     <= '0';
                st1_tlast      <= '0';
                st1_tuser      <= '0';
                st1_tdata      <= (others => '0');
                m_tvalid_int   <= '0';
                m_axis_tlast   <= '0';
                m_axis_tuser   <= '0';
                m_axis_tdata   <= (others => '0');
                act_en_grading <= '0';
                act_en_lut     <= '1';
                act_c_rr <= 346; act_c_rg <= -45; act_c_rb <= -45;
                act_c_gr <= -45; act_c_gg <= 346; act_c_gb <= -45;
                act_c_br <= -45; act_c_bg <= -45; act_c_bb <= 346;
                act_off_r <= 0;  act_off_g <= 0;  act_off_b <= 0;

            elsif s_tready_int = '1' then
                -- Frame-Sync: Neue AXI-Lite-Parameter exakt am Bildanfang übernehmen
                if s_axis_tvalid = '1' and s_axis_tuser = '1' then
                    act_en_grading <= reg_ctrl(0);
                    act_en_lut     <= reg_ctrl(1);
                    act_c_rr  <= reg_c_rr;  act_c_rg  <= reg_c_rg;  act_c_rb  <= reg_c_rb;
                    act_c_gr  <= reg_c_gr;  act_c_gg  <= reg_c_gg;  act_c_gb  <= reg_c_gb;
                    act_c_br  <= reg_c_br;  act_c_bg  <= reg_c_bg;  act_c_bb  <= reg_c_bb;
                    act_off_r <= reg_off_r; act_off_g <= reg_off_g; act_off_b <= reg_off_b;
                end if;

                -- STUFE 0: Digilent RBG entpacken & optional 1D-LUT anwenden
                st0_tvalid <= s_axis_tvalid;
                st0_tlast  <= s_axis_tlast;
                st0_tuser  <= s_axis_tuser;
                st0_tdata  <= s_axis_tdata;

                if s_axis_tvalid = '1' then
                    r_idx := to_integer(unsigned(s_axis_tdata(23 downto 16)));
                    b_idx := to_integer(unsigned(s_axis_tdata(15 downto 8)));
                    g_idx := to_integer(unsigned(s_axis_tdata(7 downto 0)));

                    if act_en_lut = '1' then
                        st0_r <= VLOG_LUT(r_idx);
                        st0_g <= VLOG_LUT(g_idx);
                        st0_b <= VLOG_LUT(b_idx);
                    else
                        st0_r <= r_idx;
                        st0_g <= g_idx;
                        st0_b <= b_idx;
                    end if;
                end if;

                -- STUFE 1: 3x3 Farbmatrix-Multiplikationen (DSP48)
                st1_tvalid <= st0_tvalid;
                st1_tlast  <= st0_tlast;
                st1_tuser  <= st0_tuser;
                st1_tdata  <= st0_tdata;

                if st0_tvalid = '1' then
                    p_rr <= act_c_rr * st0_r;  p_rg <= act_c_rg * st0_g;  p_rb <= act_c_rb * st0_b;
                    p_gr <= act_c_gr * st0_r;  p_gg <= act_c_gg * st0_g;  p_gb <= act_c_gb * st0_b;
                    p_br <= act_c_br * st0_r;  p_bg <= act_c_bg * st0_g;  p_bb <= act_c_bb * st0_b;
                end if;

                -- STUFE 2: Summieren, durch 256 teilen, Offset addieren, clampen
                m_tvalid_int <= st1_tvalid;
                m_axis_tlast <= st1_tlast;
                m_axis_tuser <= st1_tuser;

                if st1_tvalid = '1' then
                    if (sw0_sync2 = '1') or (act_en_grading = '1') then
                        r_sum := ((p_rr + p_rg + p_rb + 128) / 256) + act_off_r;
                        g_sum := ((p_gr + p_gg + p_gb + 128) / 256) + act_off_g;
                        b_sum := ((p_br + p_bg + p_bb + 128) / 256) + act_off_b;

                        r_out := clamp_8bit(r_sum);
                        g_out := clamp_8bit(g_sum);
                        b_out := clamp_8bit(b_sum);

                        m_axis_tdata <= r_out & b_out & g_out;
                    else
                        m_axis_tdata <= st1_tdata;
                    end if;
                end if;
            end if;
        end if;
    end process;

end Behavioral;