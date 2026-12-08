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
        m_axis_tuser   : out STD_LOGIC
    );
end video_passthrough;

architecture Behavioral of video_passthrough is

    -- =========================================================================
    -- 3x3 Farbmatrix-Koeffizienten (Festkomma skaliert mit 256 -> 1.0 = 256)
    -- Beispiel: Sepia-Look (sofort sichtbar beim Umschalten von SW0)
    -- =========================================================================
    constant C_RR : integer := 101;  -- 0.393 * 256
    constant C_RG : integer := 197;  -- 0.769 * 256
    constant C_RB : integer := 48;   -- 0.189 * 256

    constant C_GR : integer := 89;   -- 0.349 * 256
    constant C_GG : integer := 176;  -- 0.686 * 256
    constant C_GB : integer := 43;   -- 0.168 * 256

    constant C_BR : integer := 70;   -- 0.272 * 256
    constant C_BG : integer := 137;  -- 0.534 * 256
    constant C_BB : integer := 34;   -- 0.131 * 256

    -- 2-FF Synchronizer für SW0
    signal sw0_sync1, sw0_sync2 : STD_LOGIC := '0';

    -- Pipeline-Stufe 1 (Multiplikationen + durchgereichte Steuersignale)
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

    -- Backpressure für beide Pipeline-Stufen gemeinsam
    s_tready_int  <= m_axis_tready or (not m_tvalid_int);
    s_axis_tready <= s_tready_int;
    m_axis_tvalid <= m_tvalid_int;

    process(aclk)
        variable r_in, g_in, b_in    : integer range 0 to 255;
        variable r_sum, g_sum, b_sum : integer range -2097152 to 2097151;
        variable r_out, g_out, b_out : STD_LOGIC_VECTOR(7 downto 0);
    begin
        if rising_edge(aclk) then
            -- Schalter ins 148,5-MHz-Taktgebiet synchronisieren
            sw0_sync1 <= sw0;
            sw0_sync2 <= sw0_sync1;

            if aresetn = '0' then
                st1_tvalid   <= '0';
                st1_tlast    <= '0';
                st1_tuser    <= '0';
                st1_tdata    <= (others => '0');
                m_tvalid_int <= '0';
                m_axis_tlast <= '0';
                m_axis_tuser <= '0';
                m_axis_tdata <= (others => '0');

            elsif s_tready_int = '1' then
                -- =============================================================
                -- STUFE 1: Kanäle entpacken & 9 Multiplikationen ausführen
                -- Digilent RBG-Format: [23:16]=R, [15:8]=B, [7:0]=G
                -- =============================================================
                st1_tvalid <= s_axis_tvalid;
                st1_tlast  <= s_axis_tlast;
                st1_tuser  <= s_axis_tuser;
                st1_tdata  <= s_axis_tdata;

                if s_axis_tvalid = '1' then
                    r_in := to_integer(unsigned(s_axis_tdata(23 downto 16)));
                    b_in := to_integer(unsigned(s_axis_tdata(15 downto 8)));
                    g_in := to_integer(unsigned(s_axis_tdata(7 downto 0)));

                    p_rr <= C_RR * r_in;  p_rg <= C_RG * g_in;  p_rb <= C_RB * b_in;
                    p_gr <= C_GR * r_in;  p_gg <= C_GG * g_in;  p_gb <= C_GB * b_in;
                    p_br <= C_BR * r_in;  p_bg <= C_BG * g_in;  p_bb <= C_BB * b_in;
                end if;

                -- =============================================================
                -- STUFE 2: Summieren, durch 256 teilen, clampen & ausgeben
                -- =============================================================
                m_tvalid_int <= st1_tvalid;
                m_axis_tlast <= st1_tlast;
                m_axis_tuser <= st1_tuser;

                if st1_tvalid = '1' then
                    if sw0_sync2 = '1' then
                        r_sum := (p_rr + p_rg + p_rb + 128) / 256;
                        g_sum := (p_gr + p_gg + p_gb + 128) / 256;
                        b_sum := (p_br + p_bg + p_bb + 128) / 256;

                        r_out := clamp_8bit(r_sum);
                        g_out := clamp_8bit(g_sum);
                        b_out := clamp_8bit(b_sum);

                        -- Wieder im Digilent RBG-Format ausgeben
                        m_axis_tdata <= r_out & b_out & g_out;
                    else
                        -- 1:1 Passthrough (Originalbild)
                        m_axis_tdata <= st1_tdata;
                    end if;
                end if;
            end if;
        end if;
    end process;

end Behavioral;