# plain.ps1: a plain window that is moved by its picture and has a timer, without Loom. It checks shoot.ps1 before the long build: here the timer must go on in a move
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace P -Name I -MemberDefinition '[DllImport("user32.dll")] public static extern bool ReleaseCapture(); [DllImport("user32.dll")] public static extern IntPtr SendMessageW(IntPtr window, uint kind, IntPtr first, IntPtr second);'
$form = New-Object Windows.Forms.Form -Property @{ Text = 'film'; FormBorderStyle = 'None'; TopMost = $true; StartPosition = 'Manual'; Location = '120,160'; Size = '320,180'; BackColor = 'Orange' }
$bar = New-Object Windows.Forms.Panel -Property @{ BackColor = 'Black'; Size = '12,180'; Enabled = $false }; $form.Controls.Add($bar); $script:step = 0
$form.add_MouseDown({ [void][P.I]::ReleaseCapture(); [void][P.I]::SendMessageW($form.Handle, 0xA1, [IntPtr]2, [IntPtr]::Zero) })
$timer = New-Object Windows.Forms.Timer -Property @{ Interval = 20 }
$timer.add_Tick({ $script:step++; $bar.Left = ($script:step % 100) * 3; [Console]::Out.WriteLine("step $([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()) $($script:step)"); [Console]::Out.Flush() }); $timer.Start()
[Windows.Forms.Application]::Run($form)
