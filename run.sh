#!/bin/bash

rm -rf ./vivado_prj/
vivado -mode batch -source vivado_create_project_script.tcl

rm vivado*.jou
rm vivado*.log
rm vivado_pid*.str
rm -rf .Xil

cd ./vivado_prj/
for entry in `ls ./*.xpr`; do
    echo $entry
    vivado $entry &
done