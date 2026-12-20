@echo off
rem Builds the Contractor's three plugins from the C files beside this script.
rem contractor-dress.asi and contractor-prone.asi: MSVC (Visual Studio 2022 Build Tools, x64). Run
rem   from an "x64 Native Tools Command Prompt for VS 2022" (or after vcvars64.bat).
rem contractor-pay.asi: Zig 0.17.1 (zig cc, x86_64-windows-gnu). Put zig.exe on PATH.
rem Apart from build timestamps, the results are the same bytes as the released plugins.
cd /d "%~dp0"
cl /nologo /LD /O2 /W4 /GS /wd4100 /wd4996 contractor_dress.c /link kernel32.lib /OUT:contractor-dress.asi || exit /b 1
cl /nologo /LD /O2 /W4 /GS /wd4100 /wd4996 contractor_prone.c /link kernel32.lib /OUT:contractor-prone.asi || exit /b 1
zig cc -target x86_64-windows-gnu -shared -O2 -Wall -Wextra -o contractor-pay.asi contractor_pay.c -lkernel32 || exit /b 1
echo Built contractor-dress.asi, contractor-prone.asi and contractor-pay.asi
