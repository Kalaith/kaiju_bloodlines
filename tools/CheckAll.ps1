# Run the headless scenarios in separate Godot processes (PowerShell 7).
[CmdletBinding()]
param(
    [ValidateRange(1, 32)][int]$ThrottleLimit = 8,
    [ValidateRange(1, 3600)][int]$TimeoutSeconds = 300,
    [string]$Module = '',
    [string]$Godot = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
)

$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) { throw 'PowerShell 7 is required.' }
if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) { throw "Godot not found: $Godot" }
$project = Split-Path -Parent $PSScriptRoot
$runner = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'sim_checks.gd') -Raw
$modules = @([regex]::Matches($runner, '"res://tools/checks/(checks_\w+)\.gd"') | ForEach-Object { $_.Groups[1].Value })
if ($modules.Count -eq 0 -or @($modules | Select-Object -Unique).Count -ne $modules.Count) {
    throw 'Could not determine the unique check modules from sim_checks.gd.'
}
if ($Module) {
    if ($Module -notin $modules) { throw "Unknown module: $Module" }
    $modules = @($Module)
}

# Godot's --module and --only use substring matching. Verify the selectors
# before starting processes, and verify the actual scenario names afterwards.
$parts = @()
foreach ($name in $modules) {
    $matches = @($modules | Where-Object { $_.Contains($name) })
    if ($matches.Count -ne 1) { throw "Ambiguous module selector: $name" }
    $source = Get-Content -LiteralPath (Join-Path $PSScriptRoot "checks/$name.gd") -Raw
    $checks = @([regex]::Matches($source, '(?m)^func (check_\w+)\(') | ForEach-Object { $_.Groups[1].Value })
    if ($checks.Count -eq 0) { throw "No checks found in $name" }
    # Fight scenarios are expensive. Run each separately, including all four
    # team cases. Other modules can run in one process apiece.
    if ($name -eq 'checks_fights') {
        foreach ($check in $checks) {
            $selected = @($checks | Where-Object { $_.Contains($check) })
            if ($selected.Count -ne 1) { throw "Ambiguous check selector: $check" }
            $parts += [pscustomobject]@{ Module = $name; Only = $check; Expected = $selected }
        }
    } else {
        $parts += [pscustomobject]@{ Module = $name; Only = ''; Expected = $checks }
    }
}

# Start the longest scenarios early so they do not hold up the last batch.
$parts = @($parts | Sort-Object -Stable -Property @{
    Expression = {
        if ($_.Only -like 'check_no_form_rules_teams_*') { 0 }
        elseif ($_.Only -like 'check_no_form_rules_alone_*') { 1 }
        else { 2 }
    }
})
$temporary = Join-Path ([IO.Path]::GetTempPath()) ('kaiju-checks-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($temporary)
$timer = [Diagnostics.Stopwatch]::StartNew()
try {
    $results = @($parts | ForEach-Object -ThrottleLimit $ThrottleLimit -Parallel {
        $part = $_
        $label = if ($part.Only) { $part.Only } else { $part.Module }
        $process = $null
        try {
            $start = [Diagnostics.ProcessStartInfo]::new()
            $start.FileName = $using:Godot
            $start.WorkingDirectory = $using:project
            $start.UseShellExecute = $false
            $start.CreateNoWindow = $true
            $start.RedirectStandardOutput = $true
            $start.RedirectStandardError = $true
            $arguments = @('--headless', '--path', $using:project, '--audio-driver', 'Dummy',
                '--log-file', (Join-Path $using:temporary ("$label.log")),
                '--script', 'res://tools/sim_checks.gd', '--', "--module=$($part.Module)")
            if ($part.Only) { $arguments += "--only=$($part.Only)" }
            foreach ($argument in $arguments) { $start.ArgumentList.Add($argument) }
            $process = [Diagnostics.Process]::Start($start)
            $stdout = $process.StandardOutput.ReadToEndAsync()
            $stderr = $process.StandardError.ReadToEndAsync()
            if (-not $process.WaitForExit($using:TimeoutSeconds * 1000)) {
                $process.Kill($true)
                $process.WaitForExit()
                throw "Timed out after $using:TimeoutSeconds seconds"
            }
            $output = $stdout.GetAwaiter().GetResult()
            $errors = $stderr.GetAwaiter().GetResult()
            $records = [regex]::Matches($output, '(?m)^(PASS|FAIL)  (check_\w+)\s+\(')
            $actual = @($records | ForEach-Object { $_.Groups[2].Value })
            $difference = @(Compare-Object -ReferenceObject $part.Expected -DifferenceObject $actual)
            $failed = @($records | Where-Object { $_.Groups[1].Value -eq 'FAIL' }).Count
            $engineError = ($output + "`n" + $errors) -match '(?m)^(SCRIPT ERROR|ERROR):'
            $ok = $process.ExitCode -eq 0 -and $failed -eq 0 -and -not $engineError -and $difference.Count -eq 0
            [pscustomobject]@{ Label = $label; Ok = $ok; Ran = $actual.Count; Code = $process.ExitCode
                Detail = if ($ok) { '' } else { "Expected $($part.Expected.Count), got $($actual.Count); exit $($process.ExitCode)`n$output`n$errors" } }
        } catch {
            [pscustomobject]@{ Label = $label; Ok = $false; Ran = 0; Code = -1; Detail = $_.Exception.Message }
        } finally {
            if ($null -ne $process) { $process.Dispose() }
        }
    })
    foreach ($result in $results | Sort-Object Label) {
        $status = if ($result.Ok) { 'PASS' } else { 'FAIL' }
        Write-Host "$status  $($result.Label) ($($result.Ran) checks)"
        if (-not $result.Ok) { Write-Host $result.Detail }
    }
    $ran = ($results | Measure-Object -Property Ran -Sum).Sum
    $expected = ($parts | ForEach-Object { $_.Expected.Count } | Measure-Object -Sum).Sum
    $failedParts = @($results | Where-Object { -not $_.Ok }).Count
    $timer.Stop()
    Write-Host ("{0} of {1} checks ran, {2} failed parts, {3:N1}s" -f $ran, $expected, $failedParts, $timer.Elapsed.TotalSeconds)
    if ($ran -ne $expected -or $failedParts -gt 0 -or $results.Count -ne $parts.Count) { exit 1 }
} finally {
    # Only remove the unique directory created above.
    $resolved = [IO.Path]::GetFullPath($temporary)
    $tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
    if ([IO.Path]::GetDirectoryName($resolved) -eq $tempRoot -and [IO.Path]::GetFileName($resolved) -like 'kaiju-checks-*') {
        [IO.Directory]::Delete($resolved, $true)
    }
}
