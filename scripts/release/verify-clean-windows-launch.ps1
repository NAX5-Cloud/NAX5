param(
    [Parameter(Mandatory = $true)]
    [string]$BundleDir,
    [string]$InstallerExe = '',
    [int]$SettleSeconds = 8
)

$ErrorActionPreference = 'Stop'

function Assert-ChiakiStopped {
    if (Get-Process -Name chiaki -ErrorAction SilentlyContinue) {
        throw "Existing chiaki process, refusing to interrupt it"
    }
    Start-Sleep -Seconds 1
}

function Test-ChiakiLaunch {
    param([Parameter(Mandatory = $true)][string]$AppDir)

    # CI runs without a GPU. Both archives and Inno have already been built.
    $added = @()
    try {
        if ($env:GITHUB_ACTIONS -eq 'true' -and $env:NAX5_SMOKE_MESA) {
            foreach ($dll in Get-ChildItem -LiteralPath $env:NAX5_SMOKE_MESA -Filter '*.dll' -File) {
                if ($dll.Name -notmatch '^(opengl32|libgallium_wgl|libglapi|libglapi-0|libLLVM.*|glapi|gallium_wgl)\.dll$') { continue }
                $target = Join-Path $AppDir ($dll.Name -replace '^opengl32\.dll$', 'opengl32sw.dll')
                [IO.File]::Copy($dll.FullName, $target, $false)
                $added += $target
                Write-Host "Smoke GPU driver $($dll.Name)"
            }
        }
        Invoke-ChiakiLaunch -AppDir $AppDir
    } finally {
        foreach ($file in $added) { Remove-Item -LiteralPath $file -Force }
    }
}

function Invoke-ChiakiLaunch {
    param([Parameter(Mandatory = $true)][string]$AppDir)

    $chiaki = Join-Path $AppDir 'chiaki.exe'
    if (-not (Test-Path -LiteralPath $chiaki)) {
        throw "chiaki.exe missing in $AppDir"
    }
    $ffmpeg = @(
        (Get-ChildItem -LiteralPath $AppDir -Filter 'avutil-*.dll'),
        (Get-ChildItem -LiteralPath $AppDir -Filter 'avcodec-*.dll'),
        (Get-ChildItem -LiteralPath $AppDir -Filter 'avformat-*.dll'),
        (Get-ChildItem -LiteralPath $AppDir -Filter 'swresample-*.dll')
    ) | Where-Object { $_ }
    if ($ffmpeg.Count -lt 4) {
        throw "FFmpeg DLLs missing next to chiaki.exe in $AppDir"
    }

    Assert-ChiakiStopped

    $systemRoot = $env:SystemRoot
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $chiaki
    $psi.WorkingDirectory = $AppDir
    $psi.UseShellExecute = $false
    $psi.EnvironmentVariables['NAX5_API_BASE_URL'] = 'http://127.0.0.1:9'
    if ($env:GITHUB_ACTIONS -eq 'true' -and $env:NAX5_SMOKE_MESA) {
        # Select Qt's software library explicitly on GPU-less hosted runners.
        $psi.EnvironmentVariables['QT_OPENGL'] = 'software'
        $psi.EnvironmentVariables['GALLIUM_DRIVER'] = 'llvmpipe'
        $psi.EnvironmentVariables['QT_FORCE_STDERR_LOGGING'] = '1'
    }
    $psi.EnvironmentVariables['PATH'] = "$AppDir;$systemRoot\System32;$systemRoot"
    foreach ($name in @('MSYSTEM', 'MSYS', 'MINGW_PREFIX', 'MSYSTEM_PREFIX', 'PKG_CONFIG_PATH', 'CHERE_INVOKING')) {
        $psi.EnvironmentVariables.Remove($name)
    }

    $keys = @()
    foreach ($entry in $psi.EnvironmentVariables.GetEnumerator()) {
        $keys += $entry.Key
    }
    foreach ($key in $keys) {
        if ($key -eq 'PATH') { continue }
        $value = $psi.EnvironmentVariables[$key]
        if ($value -and $value -match 'msys64') {
            $psi.EnvironmentVariables.Remove($key)
        }
    }

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    if (-not $proc.Start()) {
        throw "failed to start $chiaki"
    }

    Start-Sleep -Seconds $SettleSeconds
    if ($proc.HasExited) {
        throw "chiaki.exe exited immediately with code $($proc.ExitCode) from $AppDir"
    }

    Stop-Process -Id $proc.Id -Force
    try {
        $proc.WaitForExit(10000) | Out-Null
    } catch {
        Assert-ChiakiStopped
    }
    Write-Host "CLEAN_LAUNCH_OK dir=$AppDir pid=$($proc.Id)"
}

$BundleDir = (Resolve-Path -LiteralPath $BundleDir).Path
Test-ChiakiLaunch -AppDir $BundleDir

if ($InstallerExe) {
    $InstallerExe = (Resolve-Path -LiteralPath $InstallerExe).Path
    $info = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($InstallerExe)
    if ($info.FileDescription.Trim() -ne 'NAX5 Setup') {
        throw "installer FileDescription must be 'NAX5 Setup', got '$($info.FileDescription.Trim())'"
    }

    $dest = Join-Path $env:TEMP ("nax5-inno-smoke-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $dest | Out-Null
    try {
        $setup = Start-Process -FilePath $InstallerExe -ArgumentList @(
            '/VERYSILENT',
            '/SUPPRESSMSGBOXES',
            '/NORESTART',
            '/CURRENTUSER',
            '/NAX5SMOKE=1',
            '/GROUP=NAX5-Smoke',
            "/DIR=`"$dest`""
        ) -Wait -PassThru
        if ($setup.ExitCode -ne 0) {
            throw "Inno installer exited $($setup.ExitCode)"
        }
        $linkPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'NAX5-Smoke\NAX5 (OpenGL).lnk'
        if (!(Test-Path -LiteralPath $linkPath)) { throw "OpenGL shortcut missing" }
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut($linkPath)
        # TEMP may use an 8.3 user name while WScript expands the shortcut.
        $fs = New-Object -ComObject Scripting.FileSystemObject
        $expected = $fs.GetFile((Join-Path $dest 'chiaki.exe')).ShortPath
        if ($link.Arguments -ne '--opengl' -or $fs.GetFile($link.TargetPath).ShortPath -ne $expected) {
            throw "Wrong OpenGL shortcut"
        }
        Write-Host "OPENGL_SHORTCUT_OK"
        Test-ChiakiLaunch -AppDir $dest
    } finally {
        Assert-ChiakiStopped
        $unins = Get-ChildItem -LiteralPath $dest -Filter 'unins*.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($unins) {
            $uninstall = Start-Process -FilePath $unins.FullName -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -Wait -PassThru
            if ($uninstall.ExitCode -ne 0) {
                throw "uninstall exited $($uninstall.ExitCode)"
            }
        }
        if (Test-Path -LiteralPath $dest) {
            Remove-Item -LiteralPath $dest -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Host "CLEAN_INSTALLER_OK exe=$InstallerExe"
}
