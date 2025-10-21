# ===========================================================
# run_wave.tcl 
# ===========================================================

# -----------------------------------------------------------
# STEP 1: Detect top-level testbench automatically
# -----------------------------------------------------------
# 'find instances' lists all instances in the design hierarchy.
# The first entry (index 0) is the top-level simulation instance.
set all_insts [find instances *]
set tb_name [lindex $all_insts 0]
# Trim the leading '/' if present
if {[string match "/*" $tb_name]} {
    set tb_name [string range $tb_name 1 end]
}

puts "Detected top-level testbench: $tb_name"

# -----------------------------------------------------------
# STEP 2: Maintain a record of already-added signals
# -----------------------------------------------------------
if {![info exists ::added_waves]} {
    set ::added_waves {}
}

# -----------------------------------------------------------
# STEP 3: Stop and restart simulation
# -----------------------------------------------------------
if {[runStatus] == "running"} {
    puts "Simulation is running — stopping..."
    stop
}

puts "Restarting simulation..."
restart -force

# -----------------------------------------------------------
# STEP 4: Find all testbench signals (non-recursive)
# -----------------------------------------------------------
set tb_signals [find signals /$tb_name/*]

# -----------------------------------------------------------
# STEP 5: Add only signals not already recorded
# -----------------------------------------------------------
foreach sig $tb_signals {
    if {[lsearch -exact $::added_waves $sig] == -1} {
        add wave $sig
        lappend ::added_waves $sig
    }
}

# -----------------------------------------------------------
# STEP 6: Configure waveform display
# -----------------------------------------------------------
quietly WaveActivateNextPane
configure wave -namecolwidth 200
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -timelineunits ns

# -----------------------------------------------------------
# STEP 7: Run and zoom full
# -----------------------------------------------------------
puts "Running simulation..."
run -all
wave zoom full

puts "meow"
