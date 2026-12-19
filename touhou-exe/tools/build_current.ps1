[CmdletBinding()]
param([switch]$SkipSmoke, [string]$Version = '')

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$gamePath = Join-Path $projectRoot 'game'
$enginePath = Join-Path $projectRoot 'toolchain/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe'
$releasePath = Join-Path $projectRoot 'releases/current'
$integrationPath = Join-Path $projectRoot 'verification/build'
$outputExe = Join-Path $releasePath 'TouhouNumbers.exe'
$outputPck = Join-Path $releasePath 'TouhouNumbers.pck'
$exportLog = Join-Path $integrationPath 'export-build-output.md'
$runtimeLog = Join-Path $integrationPath 'export-native-runtime.md'
$nativeStdout = Join-Path $integrationPath 'export-native-stdout.md'
$nativeStderr = Join-Path $integrationPath 'export-native-stderr.md'
$reportPath = Join-Path $integrationPath 'export-verification.json'
$expectedVersion = '4.7.2.stable.official.ed1daf0bf'
$expectedTemplateHash = 'D34D36F3BE1A6C49C56525AE86469B92E4F417DDF0B43CF00DD80C385C4B0562'
$templatePath = Join-Path $projectRoot 'toolchain/godot-4.7.2/templates/windows_release_x86_64.exe'

function Test-RuntimePack([string]$PackPath) {
    # Godot PCK v4 directory layout, verified against official 4.7.2 source.
    # No source JSON or assets are reconstructed from an alternate game tree.
    $bytes = [System.IO.File]::ReadAllBytes($PackPath)
    $stream = [System.IO.MemoryStream]::new($bytes, $false)
    $reader = [System.IO.BinaryReader]::new($stream)
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $entries = [System.Collections.Generic.List[object]]::new()
    $packedCatalog = $null
    try {
        if ([System.Text.Encoding]::ASCII.GetString($reader.ReadBytes(4)) -ne 'GDPC') { throw 'Invalid PCK signature' }
        $packVersion = $reader.ReadUInt32()
        if ($packVersion -ne 4) { throw "Unsupported package verification version: $packVersion" }
        $null = $stream.Seek(20, [System.IO.SeekOrigin]::Begin)
        $packFlags = $reader.ReadUInt32()
        if (($packFlags -band 1) -ne 0) { throw 'Unexpected encrypted PCK directory' }
        $fileBase = $reader.ReadUInt64()
        $directoryOffset = $reader.ReadUInt64()
        $null = $stream.Seek([long]$directoryOffset, [System.IO.SeekOrigin]::Begin)
        $count = $reader.ReadUInt32()
        for ($i = 0; $i -lt $count; $i++) {
            $nameLength = $reader.ReadUInt32()
            $name = [System.Text.Encoding]::UTF8.GetString($reader.ReadBytes([int]$nameLength)).TrimEnd([char]0)
            $offset = $reader.ReadUInt64()
            $length = $reader.ReadUInt64()
            $expectedMd5 = [System.BitConverter]::ToString($reader.ReadBytes(16))
            $flags = $reader.ReadUInt32()
            if ($flags -ne 0) { throw "Unexpected packaged file flags: $name" }
            if ($fileBase + $offset + $length -gt $bytes.LongLength) { throw "PCK entry outside file: $name" }
            $actualMd5 = [System.BitConverter]::ToString($md5.ComputeHash($bytes, [int]($fileBase + $offset), [int]$length))
            if ($actualMd5 -ne $expectedMd5) { throw "PCK entry integrity mismatch: $name" }
            if ($name -match '^(tests|fixtures)/|\.md$|\.wav($|\.|-)' ) { throw "Excluded source material entered PCK: $name" }
            $entries.Add([ordered]@{ path = $name; bytes = $length; storedMd5Matched = $true })
            if ($name -eq 'data/assets-manifest.json') {
                $packedCatalog = [System.Text.Encoding]::UTF8.GetString($bytes, [int]($fileBase + $offset), [int]$length) | ConvertFrom-Json
            }
        }
        $requiredJson = @('data/concept-v22.json', 'data/assets-manifest.json', 'content/story/story.zh-CN.json', 'content/story/dialogue_routes.json', 'content/story/stage_directions.json')
        $actualJson = @($entries | Where-Object { $_.path.EndsWith('.json') } | ForEach-Object { $_.path })
        $jsonDifference = @(Compare-Object ($requiredJson | Sort-Object) ($actualJson | Sort-Object))
        if ($jsonDifference.Count -ne 0) { throw 'PCK JSON set differs from the five runtime JSON files' }
        if ($null -eq $packedCatalog) { throw 'PCK asset catalog was not parsed' }
        $packedNames = @($entries | ForEach-Object { $_.path })
        $declaredDelivered = @($packedCatalog.assets | Where-Object { $_.status -in @('ready', 'temporary') })
        foreach ($asset in $declaredDelivered) {
            if ($asset.file -notin $packedNames -and ($asset.file + '.import') -notin $packedNames -and ($asset.file + '.remap') -notin $packedNames) {
                throw "Delivered catalog asset missing from PCK: $($asset.id)"
            }
        }
        $coverage = [ordered]@{ deliveredAssets = $declaredDelivered.Count; allDeliveredPathsPresent = $true; plannedRequirements = @($packedCatalog.assets | Where-Object { $_.status -eq 'planned' }).Count; nativeStartupDoesNotClaimAllStagesVisuallyComplete = $true }
        return [ordered]@{ packVersion = $packVersion; fileCount = $count; allStoredMd5Matched = $true; excludedSourcesAbsent = $true; runtimeJsonFiles = $actualJson; assetCoverage = $coverage; entries = $entries }
    } finally {
        $md5.Dispose()
        $reader.Dispose()
        $stream.Dispose()
    }
}

foreach ($required in @($enginePath, $templatePath, (Join-Path $gamePath 'export_presets.cfg'))) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Missing build input: $required" }
}
$projectConfig = Get-Content -LiteralPath (Join-Path $gamePath 'project.godot') -Raw
if ([string]::IsNullOrWhiteSpace($Version)) {
    $match = [regex]::Match($projectConfig, '(?m)^config/version="([^"]+)"')
    if (-not $match.Success) { throw 'Missing project version' }
    $Version = $match.Groups[1].Value
}
if ($Version -notmatch '^TN-EXE-P[0-9]+\.[0-9]+(?:\.[0-9]+)?$') { throw 'Invalid project version' }
if ($projectConfig -notmatch ('(?m)^config/version="' + [regex]::Escape($Version) + '"\r?$')) {
    throw 'Requested release version does not match project.godot'
}
$actualVersion = (& $enginePath --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $actualVersion -ne $expectedVersion) { throw "Unexpected Godot version: $actualVersion" }
if ((Get-FileHash -LiteralPath $templatePath -Algorithm SHA256).Hash -ne $expectedTemplateHash) { throw 'Release template hash mismatch' }

New-Item -ItemType Directory -Path $releasePath -Force | Out-Null
New-Item -ItemType Directory -Path $integrationPath -Force | Out-Null
$buildArguments = @('--headless', '--log-file', (Join-Path $integrationPath 'export-editor-runtime.log'), '--path', $gamePath, '--export-release', 'Windows x64 Release', $outputExe)
$mainBeforeBuild = (Get-FileHash -LiteralPath (Join-Path $gamePath 'app/main.gd') -Algorithm SHA256).Hash.ToLowerInvariant()
# Freeze exactly the production tree used by this build, not a historical version manifest.
$sourceFiles = @(Get-ChildItem -LiteralPath $gamePath -File -Recurse | Where-Object {
    $relative = [System.IO.Path]::GetRelativePath($gamePath, $_.FullName).Replace('\','/')
    $relative -notmatch '(^|/)(\.godot|tests|fixtures)/' -and $_.Extension -notin @('.uid','.import','.md')
} | ForEach-Object {
    [ordered]@{path=('game/' + [System.IO.Path]::GetRelativePath($gamePath,$_.FullName).Replace('\','/')); sha256=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()}
})
$startedAt = Get-Date
& $enginePath @buildArguments *> $exportLog
$buildExit = $LASTEXITCODE
$buildText = Get-Content -LiteralPath $exportLog -Raw
if ($buildExit -ne 0 -or $buildText -match '(?m)^(SCRIPT ERROR|ERROR):') {
    throw "Godot export failed or reported errors. Inspect $exportLog"
}
if (-not (Test-Path -LiteralPath $outputExe -PathType Leaf) -or -not (Test-Path -LiteralPath $outputPck -PathType Leaf)) {
    throw 'Export did not produce both EXE and PCK'
}
$expectedFileVersion = $Version.Replace('TN-EXE-P', '') + '.0'
$fileInfo = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($outputExe)
if ($fileInfo.ProductName -ne '东方凑十录' -or $fileInfo.FileDescription -ne '东方凑十录' -or $fileInfo.FileVersion -ne $expectedFileVersion -or $fileInfo.ProductVersion -ne $expectedFileVersion) {
    throw 'Windows product identity or version does not match the current game'
}
$windowsIdentity = [ordered]@{
    productName = $fileInfo.ProductName
    fileDescription = $fileInfo.FileDescription
    fileVersion = $fileInfo.FileVersion
    productVersion = $fileInfo.ProductVersion
    companyName = $fileInfo.CompanyName
    iconSource = 'game/assets/ui/app_icon.svg'
    iconSha256 = (Get-FileHash -LiteralPath (Join-Path $gamePath 'assets/ui/app_icon.svg') -Algorithm SHA256).Hash.ToLowerInvariant()
    passed = $true
}
$packInspection = Test-RuntimePack $outputPck
$packInspection | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $integrationPath 'export-pack-inventory.json') -Encoding utf8

$nativeResult = [ordered]@{ performed = $false; scope = 'Native exported EXE startup; not full campaign acceptance.' }
if (-not $SkipSmoke) {
    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $outputExe
    $startInfo.WorkingDirectory = $releasePath
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $nativeArguments = @('--quit-after', '120', '--log-file', $runtimeLog, '--', '--integration-test')
    foreach ($argument in $nativeArguments) { $startInfo.ArgumentList.Add($argument) }
    $nativeProcess = [System.Diagnostics.Process]::new()
    $nativeProcess.StartInfo = $startInfo
    if (-not $nativeProcess.Start()) { throw 'Could not start native exported game' }
    $stdoutTask = $nativeProcess.StandardOutput.ReadToEndAsync()
    $stderrTask = $nativeProcess.StandardError.ReadToEndAsync()
    $completed = $nativeProcess.WaitForExit(45000)
    if (-not $completed) { $nativeProcess.Kill($true); $nativeProcess.WaitForExit() }
    $stdoutText = $stdoutTask.GetAwaiter().GetResult()
    $stderrText = $stderrTask.GetAwaiter().GetResult()
    [System.IO.File]::WriteAllText($nativeStdout, $stdoutText)
    [System.IO.File]::WriteAllText($nativeStderr, $stderrText)
    $runtimeText = if (Test-Path -LiteralPath $runtimeLog) { Get-Content -LiteralPath $runtimeLog -Raw } else { '' }
    $joinedLogs = $stdoutText + "`n" + $stderrText + "`n" + $runtimeText
    $hasErrors = $joinedLogs -match '(?m)^(SCRIPT ERROR|ERROR):'
    $nativeResult = [ordered]@{
        performed = $true
        executable = $outputExe
        arguments = $nativeArguments
        exitCode = $nativeProcess.ExitCode
        timedOut = (-not $completed)
        errorsFound = $hasErrors
        stdout = $nativeStdout
        stderr = $nativeStderr
        runtimeLog = $runtimeLog
        saveScope = 'user://integration-test/ (actual main.gd --integration-test branch)'
        scope = 'Real Windows x64 executable, OpenGL Compatibility startup for 120 frames. Not full campaign acceptance.'
    }
    $nativeProcess.Dispose()
}

$files = @($outputExe, $outputPck) | ForEach-Object {
    $item = Get-Item -LiteralPath $_
    [ordered]@{ file = $item.Name; path = $item.FullName; bytes = $item.Length; sha256 = (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash.ToLowerInvariant() }
}
$totalBytes = [long]0
foreach ($file in $files) { $totalBytes += [long]$file.bytes }
$report = [ordered]@{
    version = $Version
    status = if ($SkipSmoke) { 'exported-native-smoke-not-run' } elseif ($nativeResult.exitCode -eq 0 -and -not $nativeResult.timedOut -and -not $nativeResult.errorsFound) { 'exported-native-startup-passed' } else { 'exported-native-startup-failed' }
    startedAt = $startedAt.ToString('o')
    finishedAt = (Get-Date).ToString('o')
    engineVersion = $actualVersion
    engine = $enginePath
    preset = 'Windows x64 Release'
    exportArguments = $buildArguments
    exportExitCode = $buildExit
    exportLog = $exportLog
    resourcesEmbeddedInExe = $false
    codeSigningEnabled = $false
    windowsIdentity = $windowsIdentity
    modifiesGlobalEnvironment = $false
    files = $files
    totalBytes = $totalBytes
    totalMiB = [math]::Round($totalBytes / 1MB, 2)
    packInspection = [ordered]@{ fileCount = $packInspection.fileCount; allStoredMd5Matched = $true; excludedSourcesAbsent = $true; assetCoverage = $packInspection.assetCoverage; inventory = (Join-Path $integrationPath 'export-pack-inventory.json') }
    nativeSmoke = $nativeResult
    finalDistributionZipBuilt = $false
    sourceFiles = $sourceFiles
    sourceMainSha256 = $mainBeforeBuild
    sourceMainUnchangedDuringBuild = ($mainBeforeBuild -eq (Get-FileHash -LiteralPath (Join-Path $gamePath 'app/main.gd') -Algorithm SHA256).Hash.ToLowerInvariant())
    presetSha256 = (Get-FileHash -LiteralPath (Join-Path $gamePath 'export_presets.cfg') -Algorithm SHA256).Hash.ToLowerInvariant()
}
$report | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $reportPath -Encoding utf8
Write-Output ($report | ConvertTo-Json -Depth 12)
if ($report.status -eq 'exported-native-startup-failed') { throw 'Native startup smoke failed. See export verification report.' }
