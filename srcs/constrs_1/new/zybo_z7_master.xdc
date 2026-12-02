# ----------------------------------------------------------------------------
# 1. Schalter (SW0)
# ----------------------------------------------------------------------------
set_property -dict { PACKAGE_PIN G15   IOSTANDARD LVCMOS33 } [get_ports { sw }];

# ----------------------------------------------------------------------------
# 2. HDMI RX (Eingang von Lumix S5II) - ZYBO Z7-20 (Offizielles Reference Manual)
# ----------------------------------------------------------------------------
# Taktsignale (Native MRCC Pins)
set_property -dict { PACKAGE_PIN U19   IOSTANDARD TMDS_33 } [get_ports { hdmi_rx_tmds_clk_n }];
set_property -dict { PACKAGE_PIN U18   IOSTANDARD TMDS_33 } [get_ports { hdmi_rx_tmds_clk_p }];

# Datenleitungen (Bank 34)
set_property -dict { PACKAGE_PIN W20   IOSTANDARD TMDS_33 } [get_ports { hdmi_rx_tmds_data_n[0] }];
set_property -dict { PACKAGE_PIN V20   IOSTANDARD TMDS_33 } [get_ports { hdmi_rx_tmds_data_p[0] }];
set_property -dict { PACKAGE_PIN U20   IOSTANDARD TMDS_33 } [get_ports { hdmi_rx_tmds_data_n[1] }];
set_property -dict { PACKAGE_PIN T20   IOSTANDARD TMDS_33 } [get_ports { hdmi_rx_tmds_data_p[1] }];
set_property -dict { PACKAGE_PIN P20   IOSTANDARD TMDS_33 } [get_ports { hdmi_rx_tmds_data_n[2] }];
set_property -dict { PACKAGE_PIN N20   IOSTANDARD TMDS_33 } [get_ports { hdmi_rx_tmds_data_p[2] }];

# DDC (I2C EDID)
set_property PACKAGE_PIN W18 [get_ports *hdmi_rx_ddc_scl*]
set_property IOSTANDARD LVCMOS33 [get_ports *hdmi_rx_ddc_scl*]
set_property PACKAGE_PIN Y19 [get_ports *hdmi_rx_ddc_sda*]
set_property IOSTANDARD LVCMOS33 [get_ports *hdmi_rx_ddc_sda*]

# HPD (Hot Plug Detect)
set_property PACKAGE_PIN W19 [get_ports *hdmi_rx_hpd*]
set_property IOSTANDARD LVCMOS33 [get_ports *hdmi_rx_hpd*]

# ----------------------------------------------------------------------------
# 3. HDMI TX (Ausgang zum Monitor)
# ----------------------------------------------------------------------------
# Taktsignale
set_property -dict { PACKAGE_PIN H17   IOSTANDARD TMDS_33 } [get_ports { hdmi_tx_tmds_clk_n }];
set_property -dict { PACKAGE_PIN H16   IOSTANDARD TMDS_33 } [get_ports { hdmi_tx_tmds_clk_p }];
# Datenleitungen
set_property -dict { PACKAGE_PIN D20   IOSTANDARD TMDS_33 } [get_ports { hdmi_tx_tmds_data_n[0] }];
set_property -dict { PACKAGE_PIN D19   IOSTANDARD TMDS_33 } [get_ports { hdmi_tx_tmds_data_p[0] }];
set_property -dict { PACKAGE_PIN B20   IOSTANDARD TMDS_33 } [get_ports { hdmi_tx_tmds_data_n[1] }];
set_property -dict { PACKAGE_PIN C20   IOSTANDARD TMDS_33 } [get_ports { hdmi_tx_tmds_data_p[1] }];
set_property -dict { PACKAGE_PIN A20   IOSTANDARD TMDS_33 } [get_ports { hdmi_tx_tmds_data_n[2] }];
set_property -dict { PACKAGE_PIN B19   IOSTANDARD TMDS_33 } [get_ports { hdmi_tx_tmds_data_p[2] }];

# 125 MHz Onboard Clock
set_property -dict { PACKAGE_PIN K17 IOSTANDARD LVCMOS33 } [get_ports { sys_clock }];

set_property -dict { PACKAGE_PIN M14 IOSTANDARD LVCMOS33 } [get_ports { led_lock }];