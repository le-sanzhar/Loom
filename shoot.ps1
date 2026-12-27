# shoot.ps1 <program> <folder>: takes the film window by its picture with the mouse and moves it, five times each way; three pictures of the window in each move
param($program, $out)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace W -Name I -MemberDefinition @'
public struct R { public int L, T, Rt, B; }
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string kind, string title);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out R place);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint x, uint y, uint data, UIntPtr extra);
'@
[void][W.I]::SetProcessDPIAware(); New-Item -ItemType Directory -Force $out | Out-Null
function Note($t) { $t | Tee-Object -Append -FilePath $env:GITHUB_STEP_SUMMARY }
function Now { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }
function Lines($f) { $s = New-Object IO.FileStream $f, 'Open', 'Read', 'ReadWrite'; $r = New-Object IO.StreamReader $s; $t = $r.ReadToEnd(); $r.Dispose(); $t -split "`r?`n" }
function Place($w) { $r = New-Object W.I+R; [void][W.I]::GetWindowRect($w, [ref]$r); $r }
function Shot($w) { $r = Place $w; $i = New-Object Drawing.Bitmap ($r.Rt - $r.L), ($r.B - $r.T); $g = [Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($r.L, $r.T, 0, 0, $i.Size); $g.Dispose(); $i }
Note "### the film while its window is moved"; Note '```'; $rows = @{}
foreach ($way in 'before', 'after') {
    $env:LOOM_WAY = if ($way -eq 'before') { '0' } else { '1' }; $log = "$out/$way.txt"
    $app = Start-Process $program -PassThru -RedirectStandardOutput $log -RedirectStandardError "$out/$way-errors.txt"; Start-Sleep 8
    $w = [W.I]::FindWindow([NullString]::Value, 'film'); if ($app.HasExited -or $w -eq [IntPtr]::Zero) { Note "${way}: no film window, ended $($app.HasExited)"; Get-Content "$out/$way-errors.txt" -Tail 20; continue }
    foreach ($move in 1..5) {
        $r = Place $w; $x = [int](($r.L + $r.Rt) / 2); $y = [int](($r.T + $r.B) / 2); $sign = if ($move % 2) { 1 } else { -1 }; $shots = @()
        [void][W.I]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 300; [W.I]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 100; $t0 = Now; $next = 700
        while (($t = (Now) - $t0) -lt 2600) { [void][W.I]::SetCursorPos($x + $sign * [int]($t / 10), $y + [int]($t / 40) * $sign); if ($t -gt $next -and $shots.Count -lt 3) { $shots += Shot $w; $next += 700 }; Start-Sleep -Milliseconds 10 }
        $t1 = Now; [W.I]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); $end = Place $w; Start-Sleep -Milliseconds 700; $after = Place $w
        [void][W.I]::SetCursorPos($x, $y + 200); Start-Sleep -Milliseconds 300; $far = Place $w
        $steps = @(Lines $log | Where-Object { $_ -match '^step (\d+) ' -and [long]$Matches[1] -gt $t0 + 200 -and [long]$Matches[1] -lt $t1 }).Count
        Note "$way, move ${move}: the window went $($end.L - $r.L) px, steps of the film in $([Math]::Round(($t1 - $t0 - 200) / 1000, 1)) s: $steps; went on with the pointer after the release: $(($far.L -ne $after.L) -or ($far.T -ne $after.T))"
        for ($i = 0; $i -lt $shots.Count; $i++) { $shots[$i].Save("$out/$way-$move-$($i + 1).png") }; if ($move -eq 1) { $rows[$way] = $shots }
    }
    # one more move that isn't counted: where does the main thread stand while the button is held
    $r = Place $w; $x = [int](($r.L + $r.Rt) / 2); $y = [int](($r.T + $r.B) / 2)
    [void][W.I]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 300; [W.I]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 200
    foreach ($i in 1..60) { [void][W.I]::SetCursorPos($x + $i, $y); Start-Sleep -Milliseconds 10 }
    $cdb = Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\Debuggers\x64\cdb.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cdb) { $env:_NT_SYMBOL_PATH = "srv*$env:RUNNER_TEMP\symbols*https://msdl.microsoft.com/download/symbols;$(Split-Path $program)"; $d = Start-Process $cdb.FullName -ArgumentList "-pv -p $($app.Id) -lines -c `"~0k 90;q`"" -PassThru -NoNewWindow -RedirectStandardOutput "$out/stack-$way.txt" }
    else { $d = Start-Process lldb -ArgumentList "--batch -p $($app.Id) -o `"thread backtrace 1`" -o detach" -PassThru -NoNewWindow -RedirectStandardOutput "$out/stack-$way.txt" -RedirectStandardError "$out/stack-$way-errors.txt" }
    [void]$d.WaitForExit(150000); [W.I]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep 1
    Stop-Process $app; Start-Sleep 1
}
Note '```'
if ($rows.before -and $rows.after) {
    $sw = $rows.before[0].Width; $sh = $rows.before[0].Height; $all = New-Object Drawing.Bitmap (3 * $sw + 150), (2 * $sh + 80); $g = [Drawing.Graphics]::FromImage($all); $g.Clear('White'); $f = New-Object Drawing.Font 'Segoe UI', 14; $n = 0
    foreach ($way in 'before', 'after') { $g.DrawString($way, $f, [Drawing.Brushes]::Black, [single]10, [single](40 + $n * ($sh + 20) + $sh / 2)); for ($i = 0; $i -lt 3; $i++) { $g.DrawImage($rows[$way][$i], 100 + $i * ($sw + 15), 40 + $n * ($sh + 20), $sw, $sh) }; $n++ }
    for ($i = 0; $i -lt 3; $i++) { $g.DrawString("$([Math]::Round(0.7 * ($i + 1), 1)) s of the move", $f, [Drawing.Brushes]::Black, [single](100 + $i * ($sw + 15)), [single]8) }
    $all.Save("$out/before-after.png")
}
