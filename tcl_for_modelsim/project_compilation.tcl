#
# project_compilation.tcl - Modelsim Compilation Script
#

# Create / map the work library
if {![file exists work]} { # if work folder does not exist, return true and create a simulation library called work
    vlib work
}
#tells modelsim that logical library name work corresponds to the physical work folder, ensures mapping is corect
vmap work work 


# -----------------------------------------------------------
# Compile all Verilog / SystemVerilog source files
# -----------------------------------------------------------

# vlog = modelsim's verilog/systemVerilog compiler
# -work work, puts the compiled output into the work library
# -incr only recompiles files that have changed
# *.v compile all verilog files in the current directory, * is a wild card
#vlog -work work -incr *.v 

project compileall
puts "im a goofy goober"