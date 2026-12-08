@echo off
setlocal

set "PROJECT=%~1"
set "MODULE=%~2"

if not defined PROJECT goto usage
if not defined MODULE goto usage

echo ========================================
echo Testing %PROJECT% - %MODULE%
echo ========================================
echo.

if /I "%PROJECT%"=="01_logic_gates" goto project1
if /I "%PROJECT%"=="02_alu" goto project2
if /I "%PROJECT%"=="03_registers_memory" goto project3
if /I "%PROJECT%"=="04_decoder_immgen" goto project4
if /I "%PROJECT%"=="05_control_unit" goto project5
if /I "%PROJECT%"=="06_memory_system" goto project6
if /I "%PROJECT%"=="07_branch_nextpc" goto project7
if /I "%PROJECT%"=="08_cpu_single_cycle" goto project8
if /I "%PROJECT%"=="09_assembler_programs" goto project9
if /I "%PROJECT%"=="10_computer_io" goto project10
if /I "%PROJECT%"=="11_cpu_pipeline" goto project11

echo ERROR: Unknown project "%PROJECT%".
goto usage

:project1
set "SIM_DIR=01_logic_gates\sim"
set "TB=01_logic_gates\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -o "%OUTPUT%" 01_logic_gates\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project2
set "SIM_DIR=02_alu\sim"
set "TB=02_alu\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -o "%OUTPUT%" 01_logic_gates\src\*.v 02_alu\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project3
if /I "%MODULE%"=="ram16k" goto ram16k_skipped
set "SIM_DIR=03_registers_memory\sim"
set "TB=03_registers_memory\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"

rem Use minimal dependency lists for the 32-bit modules. Selecting the testbench
rem top prevents Icarus from elaborating unrelated top-level legacy RAM modules.
if /I "%MODULE%"=="reg32" goto project3_reg32
if /I "%MODULE%"=="regfile" goto project3_regfile

rem Legacy 03_registers_memory tests: RAM16K is deliberately not included.
rem Keep legacy naming compatibility here; reg32/regfile use targeted top-level builds below.
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -o "%OUTPUT%" ^
    01_logic_gates\src\*.v ^
    02_alu\src\*.v ^
    03_registers_memory\src\dff.v ^
    03_registers_memory\src\bit.v ^
    03_registers_memory\src\reg.v ^
    03_registers_memory\src\ram8.v ^
    03_registers_memory\src\ram64.v ^
    03_registers_memory\src\ram512.v ^
    03_registers_memory\src\pc.v ^
    03_registers_memory\src\reg32.v ^
    03_registers_memory\src\regfile.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project3_reg32
set "TOP=Reg32_tb"
echo [%TIME%] Compiling %MODULE% with only required dependencies...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    01_logic_gates\src\nand.v ^
    01_logic_gates\src\not.v ^
    01_logic_gates\src\and.v ^
    01_logic_gates\src\or.v ^
    01_logic_gates\src\mux.v ^
    03_registers_memory\src\dff.v ^
    03_registers_memory\src\bit.v ^
    03_registers_memory\src\reg.v ^
    03_registers_memory\src\reg32.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project3_regfile
set "TOP=RegFile_tb"
echo [%TIME%] Compiling %MODULE% with only required dependencies...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    01_logic_gates\src\nand.v ^
    01_logic_gates\src\not.v ^
    01_logic_gates\src\and.v ^
    01_logic_gates\src\or.v ^
    01_logic_gates\src\mux.v ^
    01_logic_gates\src\and8way.v ^
    01_logic_gates\src\decoder.v ^
    01_logic_gates\src\mux4way16.v ^
    01_logic_gates\src\mux16.v ^
    01_logic_gates\src\mux8way16.v ^
    01_logic_gates\src\mux8way32.v ^
    03_registers_memory\src\dff.v ^
    03_registers_memory\src\bit.v ^
    03_registers_memory\src\reg.v ^
    03_registers_memory\src\reg32.v ^
    03_registers_memory\src\regfile.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project4
set "SIM_DIR=04_decoder_immgen\sim"
set "TB=04_decoder_immgen\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="instr_decoder" set "TOP=InstrDecoder_tb"
if /I "%MODULE%"=="ImmGen" set "TOP=ImmGen_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" 01_logic_gates\src\*.v 04_decoder_immgen\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project5
set "SIM_DIR=05_control_unit\sim"
set "TB=05_control_unit\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="main_control" set "TOP=MainControl_tb"
if /I "%MODULE%"=="alu_control" set "TOP=AluControl_tb"
if /I "%MODULE%"=="control_unit" set "TOP=ControlUnit_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" 01_logic_gates\src\*.v 04_decoder_immgen\src\*.v 05_control_unit\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project6
set "SIM_DIR=06_memory_system\sim"
set "TB=06_memory_system\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="instr_mem" set "TOP=InstrMem_tb"
if /I "%MODULE%"=="data_mem" set "TOP=DataMem_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" 06_memory_system\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project7
set "SIM_DIR=07_branch_nextpc\sim"
set "TB=07_branch_nextpc\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="branch_cond" set "TOP=BranchCond_tb"
if /I "%MODULE%"=="next_pc" set "TOP=NextPc_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" 07_branch_nextpc\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project8
set "SIM_DIR=08_cpu_single_cycle\sim"
set "TB=08_cpu_single_cycle\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="cpu" set "TOP=Rv32iCpu_tb"
if /I "%MODULE%"=="cpu_reset" set "TOP=Rv32iCpuReset_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE% with the full CPU dependency list...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    01_logic_gates\src\*.v ^
    02_alu\src\*.v ^
    03_registers_memory\src\dff.v ^
    03_registers_memory\src\bit.v ^
    03_registers_memory\src\reg.v ^
    03_registers_memory\src\pc.v ^
    03_registers_memory\src\reg32.v ^
    03_registers_memory\src\regfile.v ^
    04_decoder_immgen\src\*.v ^
    05_control_unit\src\*.v ^
    06_memory_system\src\*.v ^
    07_branch_nextpc\src\*.v ^
    08_cpu_single_cycle\src\*.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project9
set "SIM_DIR=09_assembler_programs\sim"
set "TB=09_assembler_programs\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="programs" set "TOP=Programs_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE% with the full CPU dependency list...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    01_logic_gates\src\*.v ^
    02_alu\src\*.v ^
    03_registers_memory\src\dff.v ^
    03_registers_memory\src\bit.v ^
    03_registers_memory\src\reg.v ^
    03_registers_memory\src\pc.v ^
    03_registers_memory\src\reg32.v ^
    03_registers_memory\src\regfile.v ^
    04_decoder_immgen\src\*.v ^
    05_control_unit\src\*.v ^
    06_memory_system\src\*.v ^
    07_branch_nextpc\src\*.v ^
    08_cpu_single_cycle\src\*.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project10
set "SIM_DIR=10_computer_io\sim"
set "TB=10_computer_io\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="addr_decoder" set "TOP=AddrDecoder_tb"
if /I "%MODULE%"=="io_regs" set "TOP=IoRegs_tb"
if /I "%MODULE%"=="computer" set "TOP=Computer_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE% with the full CPU dependency list...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    01_logic_gates\src\*.v ^
    02_alu\src\*.v ^
    03_registers_memory\src\dff.v ^
    03_registers_memory\src\bit.v ^
    03_registers_memory\src\reg.v ^
    03_registers_memory\src\pc.v ^
    03_registers_memory\src\reg32.v ^
    03_registers_memory\src\regfile.v ^
    04_decoder_immgen\src\*.v ^
    05_control_unit\src\*.v ^
    06_memory_system\src\*.v ^
    07_branch_nextpc\src\*.v ^
    08_cpu_single_cycle\src\*.v ^
    10_computer_io\src\*.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project11
set "SIM_DIR=11_cpu_pipeline\sim"
set "TB=11_cpu_pipeline\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="pipeline_basic" set "TOP=PipelineBasic_tb"
if /I "%MODULE%"=="forwarding" set "TOP=Forwarding_tb"
if /I "%MODULE%"=="forwarding_unit" set "TOP=ForwardingUnit_tb"
if /I "%MODULE%"=="hazard" set "TOP=Hazard_tb"
if /I "%MODULE%"=="hazard_unit" set "TOP=HazardUnit_tb"
if /I "%MODULE%"=="branch" set "TOP=Branch_tb"
if /I "%MODULE%"=="verify" set "TOP=Verify_tb"
if /I "%MODULE%"=="trace" set "TOP=Trace_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE% with the full CPU dependency list...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    01_logic_gates\src\*.v ^
    02_alu\src\*.v ^
    03_registers_memory\src\dff.v ^
    03_registers_memory\src\bit.v ^
    03_registers_memory\src\reg.v ^
    03_registers_memory\src\pc.v ^
    03_registers_memory\src\reg32.v ^
    03_registers_memory\src\regfile.v ^
    04_decoder_immgen\src\*.v ^
    05_control_unit\src\*.v ^
    06_memory_system\src\*.v ^
    07_branch_nextpc\src\*.v ^
    08_cpu_single_cycle\src\*.v ^
    11_cpu_pipeline\src\*.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:run_simulation
echo Compilation successful.
echo.
echo [%TIME%] Starting simulation...
echo.
vvp "%OUTPUT%"
set "SIM_EXIT=%ERRORLEVEL%"
if not "%SIM_EXIT%"=="0" goto simulation_failed

echo.
echo ========================================
echo TEST COMPLETED: %PROJECT% - %MODULE%
echo ========================================
exit /b 0

:compile_failed
echo.
echo ========================================
echo COMPILATION FAILED: %PROJECT% - %MODULE%
echo ========================================
exit /b 1

:simulation_failed
echo.
echo ========================================
echo SIMULATION FAILED: %PROJECT% - %MODULE% (exit %SIM_EXIT%)
echo ========================================
exit /b %SIM_EXIT%

:missing_testbench
echo ERROR: Testbench not found: %TB%
exit /b 1

:ram16k_skipped
echo RAM16K test is intentionally excluded from this runner.
echo Its legacy simulation is not required for the RV32I CPU roadmap.
exit /b 2

:usage
echo Usage: run_test.bat 01_logic_gates^|02_alu^|03_registers_memory^|04_decoder_immgen^|05_control_unit^|06_memory_system^|07_branch_nextpc^|08_cpu_single_cycle^|09_assembler_programs^|10_computer_io^|11_cpu_pipeline MODULE
echo Example: run_test.bat 02_alu alu32
echo          run_test.bat 04_decoder_immgen ImmGen
echo          run_test.bat 04_decoder_immgen instr_decoder
echo          run_test.bat 05_control_unit control_unit
echo          run_test.bat 06_memory_system data_mem
echo          run_test.bat 07_branch_nextpc next_pc
echo          run_test.bat 08_cpu_single_cycle cpu
echo          run_test.bat 08_cpu_single_cycle cpu_reset
echo          run_test.bat 09_assembler_programs programs
echo          run_test.bat 10_computer_io computer
echo          run_test.bat 11_cpu_pipeline pipeline_basic
echo          run_test.bat 11_cpu_pipeline forwarding
echo          run_test.bat 11_cpu_pipeline forwarding_unit
echo          run_test.bat 11_cpu_pipeline hazard
echo          run_test.bat 11_cpu_pipeline hazard_unit
echo          run_test.bat 11_cpu_pipeline verify
echo          run_test.bat 11_cpu_pipeline trace
echo          run_test.bat 11_cpu_pipeline branch
exit /b 1
