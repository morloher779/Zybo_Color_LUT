### Set Path
set PRJ_NAME "Zybo_Color_LUT"

set PRJ_SCRIPT_DIR [ file dirname [ file normalize [ info script ] ] ]
set PRJ_BASE_DIR   "$PRJ_SCRIPT_DIR/vivado_prj"

# Pfad zur lokalen Digilent vivado-library
set IP_REPO_DIR    "/home/mon44107/Downloads/vivado-library-master/"

### Create Project (Zybo Z7-20)
create_project $PRJ_NAME $PRJ_BASE_DIR -part xc7z020clg400-1
set_property board_part digilentinc.com:zybo-z7-20:part0:1.1 [current_project]
set_property target_language VHDL [current_project]

### Add Digilent IP Repository (dvi2rgb, rgb2dvi)
set_property ip_repo_paths $IP_REPO_DIR [current_project]
update_ip_catalog

### Add design sources
set vhd_files [glob -nocomplain "$PRJ_SCRIPT_DIR/srcs/sources_1/new/*.vhd"]
if {[llength $vhd_files] > 0} {
    add_files -norecurse $vhd_files
}
update_compile_order -fileset sources_1

### Add simulation sources (crasht nicht, wenn Ordner noch leer ist)
set_property SOURCE_SET sources_1 [get_filesets sim_1]
set sim_files [glob -nocomplain "$PRJ_SCRIPT_DIR/srcs/sim_1/new/*.vhd"]
if {[llength $sim_files] > 0} {
    add_files -fileset sim_1 -norecurse $sim_files
}
update_compile_order -fileset sim_1

### Add constraints
set xdc_files [glob -nocomplain "$PRJ_SCRIPT_DIR/srcs/constrs_1/new/*.xdc"]
if {[llength $xdc_files] > 0} {
    add_files -fileset constrs_1 -norecurse $xdc_files
}

### Recreate Block Design & Wrapper
source "$PRJ_SCRIPT_DIR/srcs/bd/design_1.tcl"
make_wrapper -files [get_files *design_1.bd] -top
add_files -norecurse "$PRJ_BASE_DIR/${PRJ_NAME}.gen/sources_1/bd/design_1/hdl/design_1_wrapper.vhd"
set_property top design_1_wrapper [current_fileset]
update_compile_order -fileset sources_1