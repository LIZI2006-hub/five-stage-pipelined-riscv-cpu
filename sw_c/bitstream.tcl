# Run from any directory after building sw_c/firmware_c.mem.
set here [file normalize [file dirname [info script]]]
set root [file dirname $here]
set image $here/firmware_c.mem
if {![file isfile $image]} {error "Build firmware_c.mem first"}
open_project $root/riscv-cpu.xpr
if {[get_property TOP [get_filesets sources_1]] ne "basys3_top"} {error "Wrong board top"}
set mem [get_files -quiet -of_objects [get_filesets sources_1] *.mem]
if {[llength $mem] != 1 || [file normalize [lindex $mem 0]] ne $image} {
    error "Unexpected project memory image: $mem"
}
puts "GCC image: $image"
if {[get_property STATUS [get_runs synth_1]] ne "Not started"} {reset_run synth_1}
launch_runs impl_1 -to_step write_bitstream -jobs 2
wait_on_run impl_1
set run [get_runs impl_1]
if {[get_property PROGRESS $run] ne "100%"} {error "Implementation failed"}
foreach check {STATS.WNS STATS.WHS} {
    set slack [get_property $check $run]
    puts "$check = $slack ns"
    if {![string is double -strict $slack] || $slack < 0} {error "Timing check failed"}
}
file copy -force [get_property DIRECTORY $run]/basys3_top.bit $root/basys3_top.bit
puts "Bitstream: $root/basys3_top.bit"
close_project
