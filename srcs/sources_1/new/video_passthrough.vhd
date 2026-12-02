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
    signal m_tvalid_int : STD_LOGIC := '0';
    signal s_tready_int : STD_LOGIC;
    signal sw0_sync1, sw0_sync2 : STD_LOGIC := '0';
begin

    -- Backpressure sauber durchreichen
    s_tready_int  <= m_axis_tready or (not m_tvalid_int);
    s_axis_tready <= s_tready_int;
    m_axis_tvalid <= m_tvalid_int;

    process(aclk)
        variable r_in, g_in, b_in    : STD_LOGIC_VECTOR(7 downto 0);
        variable r_out, g_out, b_out : STD_LOGIC_VECTOR(7 downto 0);
    begin
        if rising_edge(aclk) then
            sw0_sync1 <= sw0;
            sw0_sync2 <= sw0_sync1;
            if aresetn = '0' then
                m_tvalid_int <= '0';
                m_axis_tdata <= (others => '0');
                m_axis_tlast <= '0';
                m_axis_tuser <= '0';
            elsif s_tready_int = '1' then
                m_tvalid_int <= s_axis_tvalid;
                m_axis_tlast <= s_axis_tlast;
                m_axis_tuser <= s_axis_tuser;

                if s_axis_tvalid = '1' then
                    if sw0_sync2 = '1' then
                    -- Eindeutiger Test: Reines Schwarz-Weiß (Grün-Kanal auf alle 3 Kanäle)
                        m_axis_tdata <= s_axis_tdata(7 downto 0) & s_axis_tdata(7 downto 0) & s_axis_tdata(7 downto 0);
                    else
                        m_axis_tdata <= s_axis_tdata;
                    end if;
                    -- Digilent RBG-Format entpacken: [23:16]=R, [15:8]=B, [7:0]=G
                    r_in := s_axis_tdata(23 downto 16);
                    b_in := s_axis_tdata(15 downto 8);
                    g_in := s_axis_tdata(7 downto 0);

                    if sw0 = '1' then
                        -- Beispiel-Effekt (z. B. Invertierung) als Live-Check für SW0
                        r_out := not r_in;
                        g_out := not g_in;
                        b_out := not b_in;
                    else
                        -- 1:1 Passthrough (hier kommt später deine Color-LUT / Matrix rein)
                        r_out := r_in;
                        g_out := g_in;
                        b_out := b_in;
                    end if;

                    -- Wieder im Digilent RBG-Format ausgeben
                    m_axis_tdata <= s_axis_tdata;
                end if;
            end if;
        end if;
    end process;

end Behavioral;