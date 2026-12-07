# GTKWave view for the single-cycle RV32I CPU.
#
# Run from the repo root (after `.\run_test.bat 08_cpu_single_cycle cpu` made the VCD):
#     gtkwave 08_cpu_single_cycle/sim/cpu.vcd --script 08_cpu_single_cycle/waves/cpu_view.tcl
#
# Before sourcing this file you may set  show_regs  to a list of register
# numbers to display, e.g.  set show_regs {1 2 3}.  Default: x1 .. x31.

if {![info exists show_regs]} {
    set show_regs {}
    for {set r 1} {$r <= 31} {incr r} { lappend show_regs $r }
}

set top  Rv32iCpu_tb
set cpu  Rv32iCpu_tb.dut

# Added traces stay highlighted, so clear any old highlight first.
gtkwave::/Edit/UnHighlight_All

# ---- clock / reset
gtkwave::addCommentTracesFromList [list "--- clock / reset ---"]
gtkwave::addSignalsFromList [list $top.clk $top.rst]

# ---- fetch
gtkwave::addCommentTracesFromList [list "--- fetch ---"]
gtkwave::addSignalsFromList [list "$cpu.pc\[31:0\]" "$cpu.next_pc\[31:0\]" "$cpu.instr\[31:0\]"]

# ---- branch / jump control
gtkwave::addCommentTracesFromList [list "--- branch / jump control ---"]
gtkwave::addSignalsFromList [list $cpu.branch $cpu.branch_taken $cpu.jump $cpu.jalr]

# ---- write-back
gtkwave::addCommentTracesFromList [list "--- write-back ---"]
gtkwave::addSignalsFromList [list $cpu.reg_write "$cpu.rd\[4:0\]" "$cpu.wb_data\[31:0\]"]

# ---- ALU
gtkwave::addCommentTracesFromList [list "--- ALU ---"]
gtkwave::addSignalsFromList [list "$cpu.alu_a\[31:0\]" "$cpu.alu_b\[31:0\]" "$cpu.alu_out\[31:0\]" $cpu.zero]

# ---- data memory
gtkwave::addCommentTracesFromList [list "--- data memory ---"]
gtkwave::addSignalsFromList [list $cpu.mem_write $cpu.mem_read "$cpu.rs2_data\[31:0\]" "$cpu.mem_rdata\[31:0\]"]

# ---- registers
gtkwave::addCommentTracesFromList [list "--- registers ---"]
foreach r $show_regs {
    gtkwave::addSignalsFromList [list "$top.x$r\[31:0\]"]
}

# ---- show the instruction as assembly text (translate filter)
gtkwave::/Edit/UnHighlight_All
gtkwave::highlightSignalsFromList [list "$cpu.instr\[31:0\]"]
set idx [gtkwave::setCurrentTranslateFile "08_cpu_single_cycle/waves/test_prog_filter.txt"]
gtkwave::installFileFilter $idx
gtkwave::/Edit/UnHighlight_All

# ---- rd as a decimal register number
gtkwave::highlightSignalsFromList [list "$cpu.rd\[4:0\]"]
gtkwave::/Edit/Data_Format/Decimal
gtkwave::/Edit/UnHighlight_All

gtkwave::/Time/Zoom/Zoom_Full
gtkwave::setTraceScrollbarRowValue 0
