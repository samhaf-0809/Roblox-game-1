Add-Type 'using System;using System.Runtime.InteropServices;public class W{[DllImport("user32.dll")]public static extern bool IsIconic(IntPtr h);[StructLayout(LayoutKind.Sequential)]public struct L{public uint s;public uint t;}[DllImport("user32.dll")]public static extern bool GetLastInputInfo(ref L l);}'
Get-Process RobloxStudioBeta | % { "$($_.Id) minimised $([W]::IsIconic($_.MainWindowHandle))" }
$l=New-Object W+L; $l.s=8; [void][W]::GetLastInputInfo([ref]$l); "idle seconds " + (([Environment]::TickCount - $l.t)/1000)
