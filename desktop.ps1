# Facts about the desktop of this computer: the session, the desktop that takes input, the screen, and whether a click sent as input reaches a window
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace W -Name I -MemberDefinition @'
[DllImport("user32.dll", SetLastError=true)] public static extern IntPtr OpenInputDesktop(uint flags, bool inherit, uint access);
[DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern bool GetUserObjectInformation(IntPtr obj, int index, System.Text.StringBuilder text, int size, out int needed);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint x, uint y, uint data, UIntPtr extra);
'@
$name = New-Object Text.StringBuilder 128; $need = 0; $desktop = [W.I]::OpenInputDesktop(0, $false, 1)
if ($desktop -ne [IntPtr]::Zero) { [void][W.I]::GetUserObjectInformation($desktop, 2, $name, 256, [ref]$need) }
$form = New-Object Windows.Forms.Form -Property @{ TopMost = $true; StartPosition = 'Manual'; Location = '100,100'; Size = '300,200' }
$script:down = 0; $script:up = 0; $form.add_MouseDown({ $script:down++ }); $form.add_MouseUp({ $script:up++ }); $form.Show()
function Pump($ms) { $w = [Diagnostics.Stopwatch]::StartNew(); while ($w.ElapsedMilliseconds -lt $ms) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 10 } }
Pump 1000; $moved = [W.I]::SetCursorPos(250, 220); Pump 200; [W.I]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Pump 300; [W.I]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Pump 300
$form.Close()
@("### the desktop of the server", "- session $((Get-Process -Id $PID).SessionId), interactive $([Environment]::UserInteractive), desktop with input: $name", "- screen $([Windows.Forms.Screen]::PrimaryScreen.Bounds)", "- the pointer was moved: $moved, a click reached the window: down $($script:down), up $($script:up)") | Tee-Object -Append -FilePath $env:GITHUB_STEP_SUMMARY
