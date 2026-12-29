#!/bin/sh
# builds wicmodern.addon32. Needs: zig on PATH or ZIG=..., ZIG_LIB=<zig folder>/lib/include, and the ReShade 6.9.1 headers in ./reshade-sdk
cd "$(dirname "$0")"; Z="${ZIG:-zig}"
printf 'LIBRARY kernel32.dll\nEXPORTS\n%s\n' "$(for f in GetModuleHandleA:4 GetProcAddress:8 K32EnumProcessModules:16 GetCurrentProcess:0 QueryPerformanceCounter:4 QueryPerformanceFrequency:4 CreateWaitableTimerExW:16 SetWaitableTimer:24 WaitForSingleObject:8 CreateFileA:28 WriteFile:20 CloseHandle:4 GetEnvironmentVariableA:12 VirtualAlloc:16 VirtualFree:12 LoadLibraryA:4; do echo "${f%:*}@${f#*:}"; done)" > k32.def
printf 'LIBRARY user32.dll\nEXPORTS\nwsprintfA\n' > u32.def
"$Z" dlltool -m i386 -k -d k32.def -l k32.lib && "$Z" dlltool -m i386 -d u32.def -l u32.lib || exit 1
"$Z" clang -target i686-pc-windows-msvc -std=c++20 -O2 -fno-exceptions -fno-rtti -fno-threadsafe-statics -fno-stack-protector -mno-stack-arg-probe -ffreestanding -fno-builtin -msse2 -isystem stub -isystem "${ZIG_LIB:?set ZIG_LIB to the zig lib/include folder}" -Wall -Wno-unused-function -c wicmodern.cpp -o wicmodern.obj &&
"$Z" lld-link -dll -entry:DllMain -nodefaultlib -out:wicmodern.addon32 wicmodern.obj k32.lib u32.lib && ls -la wicmodern.addon32
