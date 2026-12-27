# shoot.ps1 <program> <folder>: takes the film window by its picture with the mouse and moves it, five times each way; three pictures of the window in each move
param($program, $out, $argument)   # with an argument it is the check on the plain window: no look at the stack
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace W -Name I -MemberDefinition @'
public struct R { public int L, T, Rt, B; }
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll", EntryPoint="SystemParametersInfoW", SetLastError=true)] public static extern bool SetParameter(uint action, uint value, IntPtr none, uint flags);
[DllImport("user32.dll", EntryPoint="SystemParametersInfoW", SetLastError=true)] public static extern bool GetParameter(uint action, uint none, out int value, uint flags);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string kind, string title);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out R place);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
[DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint x, uint y, uint data, UIntPtr extra);
'@
[void][W.I]::SetProcessDPIAware(); New-Item -ItemType Directory -Force $out | Out-Null
function Note($t) { $t | Tee-Object -Append -FilePath $env:GITHUB_STEP_SUMMARY }
function Now { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }
function Lines($f) { $s = New-Object IO.FileStream $f, 'Open', 'Read', 'ReadWrite'; $r = New-Object IO.StreamReader $s; $t = $r.ReadToEnd(); $r.Dispose(); $t -split "`r?`n" }
function Place($w) { $r = New-Object W.I+R; [void][W.I]::GetWindowRect($w, [ref]$r); $r }
function Shot($w) { $r = Place $w; $i = New-Object Drawing.Bitmap ($r.Rt - $r.L), ($r.B - $r.T); $g = [Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($r.L, $r.T, 0, 0, $i.Size); $g.Dispose(); $i }
function Save($w, $f) { $i = Shot $w; $i.Save($f); $i.Dispose() }
# This server shows only the outline of a window that is moved. On an ordinary computer the window itself goes along, so it is switched on here, in the session of the program
function FullWindows { $v = -1; if (-not [W.I]::GetParameter(0x26, 0, [ref]$v, 0)) { throw 'the setting of whole windows cannot be read' }; $v }
$was = FullWindows; $set = [W.I]::SetParameter(0x25, 1, [IntPtr]::Zero, 3); $is = FullWindows
Note "### whole windows while they are moved: $was before, $is now (set: $set)"
if ($is -ne 1) { throw 'whole windows are still off' }
Note "### $(if ($argument) { 'the check on a plain window, without Loom' } else { 'the film of Loom' }) while its window is moved"; Note '```'; $rows = @{}
$ways = if ($argument) { @('after') } else { @('before', 'client', 'wait', 'after') }; $number = @{ before = '0'; client = '3'; wait = '4'; after = '2' }
foreach ($way in $ways) {
    $env:LOOM_WAY = $number[$way]; $log = "$out/$way.txt"
    $given = @{}; if ($argument) { $given.ArgumentList = $argument }
    $app = Start-Process $program @given -PassThru -RedirectStandardOutput $log -RedirectStandardError "$out/$way-errors.txt"; Start-Sleep 8
    $w = [W.I]::FindWindow([NullString]::Value, 'film'); if ($app.HasExited -or $w -eq [IntPtr]::Zero) { Get-Content "$out/$way-errors.txt" -Tail 20; throw "${way}: no film window, ended $($app.HasExited)" }
    foreach ($move in 1..5) {
        $r = Place $w; $x = [int](($r.L + $r.Rt) / 2); $y = [int](($r.T + $r.B) / 2); $sign = if ($move % 2) { 1 } else { -1 }; $shots = @()
        [void][W.I]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 300; [W.I]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 100; $t0 = Now; $next = 700
        while (($t = (Now) - $t0) -lt 2600) { [void][W.I]::SetCursorPos($x + $sign * [int]($t / 10), $y + [int]($t / 40) * $sign); if ($t -gt $next -and $shots.Count -lt 3) { $shots += Shot $w; $next += 700 }; Start-Sleep -Milliseconds 10 }
        $t1 = Now; [W.I]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); $end = Place $w; Start-Sleep -Milliseconds 700; $after = Place $w
        [void][W.I]::SetCursorPos($x, $y + 200); Start-Sleep -Milliseconds 300; $far = Place $w
        $times = @(Lines $log | ForEach-Object { if ($_ -match '^step (\d+) \d+$') { [long]$Matches[1] } } | Where-Object { $_ -gt $t0 -and $_ -lt $t1 })
        $last = $t0; $pause = 0; foreach ($time in $times + $t1) { $pause = [Math]::Max($pause, $time - $last); $last = $time }
        Note "$way, move ${move}: held for $($t1 - $t0) ms, the window went $($end.L - $r.L) px, steps of the film $($times.Count), the longest pause $pause ms; went on with the pointer after the release: $(($far.L -ne $after.L) -or ($far.T -ne $after.T))"
        for ($i = 0; $i -lt $shots.Count; $i++) { $shots[$i].Save("$out/$way-$move-$($i + 1).png") }; if ($move -eq 1) { $rows[$way] = $shots }
    }
    $rest = @(Lines $log | Where-Object { $_ -match '^step ' }).Count; Note "${way}: $rest steps in the whole run"; if ($rest -eq 0) { throw 'the film did not run at all, nothing is measured' }
    if ($argument) { Stop-Process $app; Start-Sleep 1; continue }
    # the window with a title: its right edge is pulled in and out, then it is carried by the title
    $m = [W.I]::FindWindow([NullString]::Value, 'main'); if ($m -eq [IntPtr]::Zero) { throw 'no window with a title' }
    foreach ($pull in 'edge in', 'edge out', 'title') {
        $r = Place $m; if ($pull -eq 'title') { $x = $r.L + 350; $y = $r.T + 14 } else { $x = $r.Rt - 4; $y = $r.B - 60 }; $sign = if ($pull -eq 'edge in') { -1 } else { 1 }
        [void][W.I]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 300; [W.I]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 100; $t0 = Now
        while (($t = (Now) - $t0) -lt 2000) { [void][W.I]::SetCursorPos($x + $sign * [int]($t / 20), $y); Start-Sleep -Milliseconds 10 }
        $t1 = Now; [W.I]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 500; $e = Place $m; [void][W.I]::SetCursorPos($x, $y - 5); Start-Sleep -Milliseconds 300; $f = Place $m
        $times = @(Lines $log | ForEach-Object { if ($_ -match '^step (\d+) \d+$') { [long]$Matches[1] } } | Where-Object { $_ -gt $t0 -and $_ -lt $t1 }); $last = $t0; $pause = 0; foreach ($time in $times + $t1) { $pause = [Math]::Max($pause, $time - $last); $last = $time }
        Note "$way, ${pull}: left $($e.L - $r.L) px, width $(($e.Rt - $e.L) - ($r.Rt - $r.L)) px, steps of the film $($times.Count), the longest pause $pause ms; went on after the release: $(($e.L -ne $f.L) -or ($e.Rt -ne $f.Rt))"
    }
    # typing while the film runs
    $r = Place $m; [void][W.I]::SetForegroundWindow($m); [void][W.I]::SetCursorPos($r.L + 120, $r.T + 510); Start-Sleep -Milliseconds 200; [W.I]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 60; [W.I]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 400
    $typed = 'thequickbrownfoxjumpsoverthelazydog' * 4; $t0 = Now
    foreach ($c in $typed.ToUpper().ToCharArray()) { [W.I]::keybd_event([byte][char]$c, 0, 0, [UIntPtr]::Zero); [W.I]::keybd_event([byte][char]$c, 0, 2, [UIntPtr]::Zero); Start-Sleep -Milliseconds 5 }
    $t1 = Now; Start-Sleep 1; $got = @(Lines $log | Where-Object { $_ -match '^text ' }) | Select-Object -Last 1; $steps = @(Lines $log | Where-Object { $_ -match '^step (\d+) ' -and [long]$Matches[1] -gt $t0 -and [long]$Matches[1] -lt $t1 }).Count
    Note "$way, typing: $($typed.Length) keys in $($t1 - $t0) ms, the text is whole and in order: $($got -eq "text $typed"), characters $([Math]::Max(0, ([string]$got).Length - 5)), steps of the film $steps"
    Save $m "$out/$way-main.png"
    # one more move that isn't counted: where does the main thread stand while the button is held
    $r = Place $w; $x = [int](($r.L + $r.Rt) / 2); $y = [int](($r.T + $r.B) / 2)
    [void][W.I]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 300; [W.I]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 200
    foreach ($i in 1..60) { [void][W.I]::SetCursorPos($x + $i, $y); Start-Sleep -Milliseconds 10 }
    $cdb = Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\Debuggers\x64\cdb.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cdb) { $env:_NT_SYMBOL_PATH = "srv*$env:RUNNER_TEMP\symbols*https://msdl.microsoft.com/download/symbols;$(Split-Path $program)"; $d = Start-Process $cdb.FullName -ArgumentList "-pv -p $($app.Id) -lines -c `"~0k 90;q`"" -PassThru -NoNewWindow -RedirectStandardOutput "$out/stack-$way.txt" }
    else { $d = Start-Process lldb -ArgumentList "--batch -p $($app.Id) -o `"thread backtrace 1`" -o detach" -PassThru -NoNewWindow -RedirectStandardOutput "$out/stack-$way.txt" -RedirectStandardError "$out/stack-$way-errors.txt" }
    [void]$d.WaitForExit(100000); [W.I]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep 1
    Stop-Process $app; Start-Sleep 1
}
Note '```'
if ($rows.before -and $rows.after) {
    $sw = $rows.before[0].Width; $sh = $rows.before[0].Height; $all = New-Object Drawing.Bitmap (3 * $sw + 150), (2 * $sh + 80); $g = [Drawing.Graphics]::FromImage($all); $g.Clear([Drawing.Color]::White); $f = New-Object Drawing.Font 'Segoe UI', 14; $n = 0
    foreach ($way in 'before', 'after') { $g.DrawString($way, $f, [Drawing.Brushes]::Black, [single]10, [single](40 + $n * ($sh + 20) + $sh / 2)); for ($i = 0; $i -lt 3; $i++) { $g.DrawImage($rows[$way][$i], 100 + $i * ($sw + 15), 40 + $n * ($sh + 20), $sw, $sh) }; $n++ }
    for ($i = 0; $i -lt 3; $i++) { $g.DrawString("$([Math]::Round(0.7 * ($i + 1), 1)) s of the move", $f, [Drawing.Brushes]::Black, [single](100 + $i * ($sw + 15)), [single]8) }
    $all.Save("$out/before-after.png")
}
