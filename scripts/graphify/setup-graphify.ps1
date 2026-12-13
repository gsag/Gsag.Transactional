[CmdletBinding()]
param(
    [switch]$Rebuild
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$graphifyOutput = Join-Path $repoRoot 'graphify-out'
$graphifyIgnore = Join-Path $repoRoot '.graphifyignore'

function Test-CommandExists {
    param([Parameter(Mandatory)][string]$Name)

    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Test-CppBuildToolsInstalled {
    # Check for cl.exe in common MSBuild locations
    $candidates = @(
        "${env:ProgramFiles(x86)}\Microsoft Visual Studio\2022\BuildTools\VC\Tools\MSVC\*\bin\Hostx64\x64\cl.exe",
        "${env:ProgramFiles}\Microsoft Visual Studio\2022\BuildTools\VC\Tools\MSVC\*\bin\Hostx64\x64\cl.exe",
        "${env:ProgramFiles(x86)}\Microsoft Visual Studio\*\2022\BuildTools\VC\Tools\MSVC\*\bin\Hostx64\x64\cl.exe"
    )

    foreach ($candidate in $candidates) {
        if (Get-ChildItem -Path $candidate -ErrorAction SilentlyContinue) {
            return $true
        }
    }
    return $false
}

function Install-CppBuildTools {
    Write-Host ''
    Write-Host 'Installing Microsoft C++ Build Tools (required for tree-sitter native compilation)...'

    # Try winget first if available
    if (Test-CommandExists -Name 'winget') {
        Write-Host 'Installing via winget...'
        winget install Microsoft.VisualStudio.2022.BuildTools --accept-source-agreements --accept-package-agreements
        if (Test-CppBuildToolsInstalled) {
            Write-Host 'C++ Build Tools installed via winget.'
            return
        }
        Write-Host 'winget install did not register Build Tools. Trying direct installer...'
    }

    # Download the web installer directly from Microsoft
    $installerPath = Join-Path $env:TEMP 'vs_buildtools.exe'
    if (-not (Test-Path -LiteralPath $installerPath)) {
        Write-Host 'Downloading vs_buildtools.exe from Microsoft...'
        Invoke-WebRequest -Uri 'https://aka.ms/vs/17/release/vs_buildtools.exe' -OutFile $installerPath
    }

    Write-Host 'Running vs_buildtools.exe installer (this may take several minutes)...'
    $process = Start-Process -FilePath $installerPath -ArgumentList '--quiet', '--wait', '--norestart', '--add', 'Microsoft.VisualStudio.Workload.VCTools' -Wait -Passthru

    if ($process.ExitCode -ne 0) {
        throw "C++ Build Tools installer exited with code $($process.ExitCode). Install manually from https://visualstudio.microsoft.com/visual-cpp-build-tools/ and re-run this script."
    }

    if (-not (Test-CppBuildToolsInstalled)) {
        throw 'C++ Build Tools installation completed but cl.exe was not found. Restart your machine and re-run this script.'
    }

    Write-Host 'C++ Build Tools installed successfully.'
}

if (-not (Test-CommandExists -Name 'uv')) {
    throw 'uv is required. Install it from https://docs.astral.sh/uv/ and run this script again.'
}

if (-not (Test-CommandExists -Name 'graphify')) {
    Write-Host 'graphify was not found. Installing graphifyy with uv...'

    # On Windows, graphifyy depends on tree-sitter which requires native
    # compilation. Ensure the Microsoft C++ Build Tools are installed before
    # proceeding, otherwise the uv tool install will fail.
    if ([Environment]::OSVersion.Platform -eq 'Win32NT') {
        if (-not (Test-CppBuildToolsInstalled)) {
            Install-CppBuildTools
        } else {
            Write-Host 'C++ Build Tools already installed.'
        }
    }

    uv tool install graphifyy
}

if (-not (Test-CommandExists -Name 'graphify')) {
    throw 'graphify is still unavailable after installation. Ensure the uv tool directory is on PATH.'
}

$requiredIgnoreEntries = @('docs/', 'tests/', 'samples/')
$existingIgnoreEntries = if (Test-Path -LiteralPath $graphifyIgnore) {
    Get-Content -LiteralPath $graphifyIgnore
} else {
    @()
}

$missingIgnoreEntries = $requiredIgnoreEntries | Where-Object {
    $_ -notin $existingIgnoreEntries
}

if ($missingIgnoreEntries.Count -gt 0) {
    Add-Content -LiteralPath $graphifyIgnore -Value $missingIgnoreEntries
}

New-Item -ItemType Directory -Path $graphifyOutput -Force | Out-Null

Push-Location $repoRoot
try {
    if ($Rebuild) {
        Write-Host 'Rebuilding the graph from src...'
    } else {
        Write-Host 'Building the graph from src...'
    }

    # Use the repository root as the output directory. The update subcommand
    # places output beside its input path, which would create src\\graphify-out.
    if ($Rebuild) {
        graphify extract src --code-only --force --no-viz --out .
    } else {
        graphify extract src --code-only --no-viz --out .
    }

    Write-Host 'Generating HTML visualization...'
    graphify export html

    Write-Host 'Running token-reduction benchmark...'
    graphify benchmark (Join-Path $graphifyOutput 'graph.json')
} finally {
    Pop-Location
}

Write-Host ''
Write-Host 'Graphify setup complete.'
Write-Host 'Daily update: .\scripts\graphify\setup-graphify.ps1'
