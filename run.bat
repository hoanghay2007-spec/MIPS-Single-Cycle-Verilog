@echo off
if not exist build mkdir build

for %%f in (testbench\*_Testbench.v) do (
    echo.
    echo ===== %%~nf =====
    iverilog -g2012 -s %%~nf -o build\%%~nf src\*.v %%f
    if errorlevel 1 goto error
    vvp build\%%~nf
    if errorlevel 1 goto error
)

echo.
echo ===== ALL TESTS COMPLETED =====
pause
exit /b 0

:error
echo TEST FAILED!
pause
exit /b 1