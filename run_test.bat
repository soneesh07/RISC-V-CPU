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

if /I "%PROJECT%"=="Project1" goto project1
if /I "%PROJECT%"=="Project2" goto project2
if /I "%PROJECT%"=="Project3" goto project3
if /I "%PROJECT%"=="Project4" goto project4
if /I "%PROJECT%"=="Project5" goto project5
if /I "%PROJECT%"=="Project6" goto project6
if /I "%PROJECT%"=="Project7" goto project7
if /I "%PROJECT%"=="Project8" goto project8
if /I "%PROJECT%"=="Project9" goto project9
if /I "%PROJECT%"=="Project10" goto project10

echo ERROR: Unknown project "%PROJECT%".
goto usage

:project1
set "SIM_DIR=Project1\sim"
set "TB=Project1\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -o "%OUTPUT%" Project1\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project2
set "SIM_DIR=Project2\sim"
set "TB=Project2\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -o "%OUTPUT%" Project1\src\*.v Project2\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project3
if /I "%MODULE%"=="ram16k" goto ram16k_skipped
set "SIM_DIR=Project3\sim"
set "TB=Project3\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"

rem Use minimal dependency lists for the 32-bit modules. Selecting the testbench
rem top prevents Icarus from elaborating unrelated top-level legacy RAM modules.
if /I "%MODULE%"=="reg32" goto project3_reg32
if /I "%MODULE%"=="regfile" goto project3_regfile

rem Legacy Project3 tests: RAM16K is deliberately not included.
rem Keep legacy naming compatibility here; reg32/regfile use targeted top-level builds below.
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -o "%OUTPUT%" ^
    Project1\src\*.v ^
    Project2\src\*.v ^
    Project3\src\dff.v ^
    Project3\src\bit.v ^
    Project3\src\reg.v ^
    Project3\src\ram8.v ^
    Project3\src\ram64.v ^
    Project3\src\ram512.v ^
    Project3\src\pc.v ^
    Project3\src\reg32.v ^
    Project3\src\regfile.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project3_reg32
set "TOP=Reg32_tb"
echo [%TIME%] Compiling %MODULE% with only required dependencies...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    Project1\src\nand.v ^
    Project1\src\not.v ^
    Project1\src\and.v ^
    Project1\src\or.v ^
    Project1\src\mux.v ^
    Project3\src\dff.v ^
    Project3\src\bit.v ^
    Project3\src\reg.v ^
    Project3\src\reg32.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project3_regfile
set "TOP=RegFile_tb"
echo [%TIME%] Compiling %MODULE% with only required dependencies...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    Project1\src\nand.v ^
    Project1\src\not.v ^
    Project1\src\and.v ^
    Project1\src\or.v ^
    Project1\src\mux.v ^
    Project1\src\and8way.v ^
    Project1\src\decoder.v ^
    Project1\src\mux4way16.v ^
    Project1\src\mux16.v ^
    Project1\src\mux8way16.v ^
    Project1\src\mux8way32.v ^
    Project3\src\dff.v ^
    Project3\src\bit.v ^
    Project3\src\reg.v ^
    Project3\src\reg32.v ^
    Project3\src\regfile.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project4
set "SIM_DIR=Project4\sim"
set "TB=Project4\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="instr_decoder" set "TOP=InstrDecoder_tb"
if /I "%MODULE%"=="ImmGen" set "TOP=ImmGen_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" Project1\src\*.v Project4\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project5
set "SIM_DIR=Project5\sim"
set "TB=Project5\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="main_control" set "TOP=MainControl_tb"
if /I "%MODULE%"=="alu_control" set "TOP=AluControl_tb"
if /I "%MODULE%"=="control_unit" set "TOP=ControlUnit_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" Project1\src\*.v Project4\src\*.v Project5\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project6
set "SIM_DIR=Project6\sim"
set "TB=Project6\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="instr_mem" set "TOP=InstrMem_tb"
if /I "%MODULE%"=="data_mem" set "TOP=DataMem_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" Project6\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project7
set "SIM_DIR=Project7\sim"
set "TB=Project7\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="branch_cond" set "TOP=BranchCond_tb"
if /I "%MODULE%"=="next_pc" set "TOP=NextPc_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE%...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" Project7\src\*.v "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project8
set "SIM_DIR=Project8\sim"
set "TB=Project8\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="cpu" set "TOP=Rv32iCpu_tb"
if /I "%MODULE%"=="cpu_reset" set "TOP=Rv32iCpuReset_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE% with the full CPU dependency list...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    Project1\src\*.v ^
    Project2\src\*.v ^
    Project3\src\dff.v ^
    Project3\src\bit.v ^
    Project3\src\reg.v ^
    Project3\src\pc.v ^
    Project3\src\reg32.v ^
    Project3\src\regfile.v ^
    Project4\src\*.v ^
    Project5\src\*.v ^
    Project6\src\*.v ^
    Project7\src\*.v ^
    Project8\src\*.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project9
set "SIM_DIR=Project9\sim"
set "TB=Project9\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="programs" set "TOP=Programs_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE% with the full CPU dependency list...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    Project1\src\*.v ^
    Project2\src\*.v ^
    Project3\src\dff.v ^
    Project3\src\bit.v ^
    Project3\src\reg.v ^
    Project3\src\pc.v ^
    Project3\src\reg32.v ^
    Project3\src\regfile.v ^
    Project4\src\*.v ^
    Project5\src\*.v ^
    Project6\src\*.v ^
    Project7\src\*.v ^
    Project8\src\*.v ^
    "%TB%"
if errorlevel 1 goto compile_failed
goto run_simulation

:project10
set "SIM_DIR=Project10\sim"
set "TB=Project10\tb\%MODULE%_tb.v"
set "OUTPUT=%SIM_DIR%\%MODULE%.vvp"
set "TOP=%MODULE%_tb"
if /I "%MODULE%"=="addr_decoder" set "TOP=AddrDecoder_tb"
if /I "%MODULE%"=="io_regs" set "TOP=IoRegs_tb"
if /I "%MODULE%"=="computer" set "TOP=Computer_tb"
if not exist "%TB%" goto missing_testbench
if not exist "%SIM_DIR%" mkdir "%SIM_DIR%"
echo [%TIME%] Compiling %MODULE% with the full CPU dependency list...
iverilog -g2012 -s "%TOP%" -o "%OUTPUT%" ^
    Project1\src\*.v ^
    Project2\src\*.v ^
    Project3\src\dff.v ^
    Project3\src\bit.v ^
    Project3\src\reg.v ^
    Project3\src\pc.v ^
    Project3\src\reg32.v ^
    Project3\src\regfile.v ^
    Project4\src\*.v ^
    Project5\src\*.v ^
    Project6\src\*.v ^
    Project7\src\*.v ^
    Project8\src\*.v ^
    Project10\src\*.v ^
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
echo Usage: run_test.bat Project1^|Project2^|Project3^|Project4^|Project5^|Project6^|Project7^|Project8^|Project9^|Project10 MODULE
echo Example: run_test.bat Project2 alu32
echo          run_test.bat Project4 ImmGen
echo          run_test.bat Project4 instr_decoder
echo          run_test.bat Project5 control_unit
echo          run_test.bat Project6 data_mem
echo          run_test.bat Project7 next_pc
echo          run_test.bat Project8 cpu
echo          run_test.bat Project8 cpu_reset
echo          run_test.bat Project9 programs
echo          run_test.bat Project10 computer
exit /b 1
