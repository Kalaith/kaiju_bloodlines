<#
.SYNOPSIS
  Runs the check modules of sim_checks.gd side by side, headless, and always ends
  within -Seconds. Modules that did not finish by then are named and count as failed.
.EXAMPLE
  .\tools\checks_all.ps1
  .\tools\checks_all.ps1 -Modules raids,realms
#>
param([string[]]$Modules = @(), [int]$Seconds = 50, [int]$AtOnce = 12)
$godot = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
$project = Split-Path -Parent $PSScriptRoot
if (-not $Modules) { $Modules = Get-ChildItem "$PSScriptRoot\checks\checks_*.gd" | ForEach-Object { $_.BaseName -replace '^checks_', '' } }
# The long modules run one process per check, and first.
$long = 'fights', 'parts', 'realms', 'champions', 'growth', 'powers', 'raids', 'bosses', 'legends'
$jobs = @(foreach ($name in $Modules | Where-Object { $_ -in $long }) {
    Select-String -Path "$PSScriptRoot\checks\checks_$name.gd" -Pattern '^func (check_\w+)' | ForEach-Object { "$name $($_.Matches[0].Groups[1].Value)" }
}) + @($Modules | Where-Object { $_ -notin $long })
$until = (Get-Date).AddSeconds($Seconds)
$waiting = [Collections.Generic.Queue[string]]::new([string[]]$jobs)
$running = @(); $bad = 0
while ($waiting.Count -or $running) {
    while ($waiting.Count -and $running.Count -lt $AtOnce -and (Get-Date) -lt $until) {
        $name = $waiting.Dequeue()
        $module, $check = $name.Split(' ')
        $log = [IO.Path]::GetTempFileName()
        $process = Start-Process $godot -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError "$log.err" -ArgumentList '--path', "`"$project`"", '--headless', '--audio-driver', 'Dummy', '--script', 'res://tools/sim_checks.gd', '--', "--module=checks_$module.gd", "--only=$check"
        $null = $process.Handle
        $running += [pscustomobject]@{ Name = $name; Process = $process; Log = $log }
    }
    $late = (Get-Date) -ge $until
    foreach ($one in @($running | Where-Object { $late -or $_.Process.HasExited })) {
        $lines = Get-Content $one.Log
        if (-not $one.Process.HasExited) {
            $one.Process.Kill($true); $bad++
            "$($one.Name): NOT FINISHED, passed so far: $(($lines | Select-String '^PASS').Count)"
        } else {
            "$($one.Name): $($lines | Select-String 'scenarios,')"
            if ($one.Process.ExitCode -ne 0) { $bad++; $lines | Select-String 'FAIL' }
        }
        $lines | Select-String '^PASS.*\((\d{2,}|[5-9])\.\ds\)' | ForEach-Object { "    slow: $_" }
        Remove-Item $one.Log, "$($one.Log).err" -ErrorAction SilentlyContinue
        $running = @($running | Where-Object { $_ -ne $one })
    }
    if ($late) { foreach ($name in $waiting) { "${name}: NOT STARTED"; $bad++ }; break }
    Start-Sleep -Milliseconds 100
}
if ($bad) { exit 1 }
