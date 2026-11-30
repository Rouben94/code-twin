<#
.SYNOPSIS
    Installs (or uninstalls) the CodeTwin VSIX into every installed TwinCAT XAE Shell for the current user.

.DESCRIPTION
    TcXaeShell 17.0 (TwinCAT 4026, VS 2022 based) and TcXaeShell 15.0 (TwinCAT 4024, VS 2017 based) each get
    their own VSIX build. TcXaeShell is a VS isolated shell, not a Visual Studio setup instance. VSIXInstaller
    cannot install into the hive the shell actually runs with (<version>_IsoShell), so this script deploys the
    extension the way the shell's Extension Manager discovers it: it extracts the VSIX into the per-user
    Extensions folder, enables it in the ExtensionManager registry key and flags the extension set as changed
    so the shell rebuilds its pkgdef cache. No admin rights needed. Close TcXaeShell before running.

.PARAMETER VsixFolder
    Folder with CodeTwin.Vsix.vsix (TcXaeShell 17.0) and CodeTwin.Vsix.Shell15.vsix (TcXaeShell 15.0).
    Defaults to the script's folder in the install folder, else the Release build output in the source tree.
#>
[CmdletBinding()]
param(
    [string]$VsixFolder,
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'

# The 32-bit TcXaeShell 15.0 registers under WOW6432Node; reading both views explicitly works from 32- and 64-bit PowerShell.
$shells = @(
    @{ Version = '17.0'; View = 'Registry64'; Vsix = 'CodeTwin.Vsix.vsix'; Build = 'bin\Release\net48' }
    @{ Version = '15.0'; View = 'Registry32'; Vsix = 'CodeTwin.Vsix.Shell15.vsix'; Build = 'bin\Shell15\Release\net48' }
)

function Test-ShellInstalled($shell) {
    $machine = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', $shell.View)
    try {
        $key = $machine.OpenSubKey("SOFTWARE\Microsoft\AppEnv\$($shell.Version)\Apps\TcXaeShell_$($shell.Version)")
        if (-not $key) { return $false }
        try { return [bool]($key.GetValue('StubExePath') | Where-Object { Test-Path -LiteralPath $_ }) } finally { $key.Dispose() }
    }
    finally { $machine.Dispose() }
}

function Find-Vsix($shell) {
    $candidates = if ($VsixFolder) { , (Join-Path $VsixFolder $shell.Vsix) } else {
        (Join-Path $PSScriptRoot $shell.Vsix), (Join-Path $PSScriptRoot "..\src\CodeTwin.Vsix\$($shell.Build)\$($shell.Vsix)")
    }
    $vsix = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $vsix) { throw "$($shell.Vsix) for TcXaeShell $($shell.Version) was not found in: $($candidates -join ', ')" }
    $vsix
}

function Update-Extension($shell, [string]$vsix) {
    $hive = "$($shell.Version)_IsoShell"
    $extensionManager = "HKCU:\Software\Beckhoff\TcXaeShell\$hive\ExtensionManager"
    $target = Join-Path $env:LOCALAPPDATA "Beckhoff\TcXaeShell\$hive\Extensions\CodeTwin"

    # Renaming fails while any file in the folder is in use, so a locked extension stays intact.
    $previous = "$target.previous"
    if (Test-Path $previous) { Remove-Item $previous -Recurse -Force }
    if (Test-Path $target) { Rename-Item -LiteralPath $target -NewName (Split-Path $previous -Leaf) }

    foreach ($subKey in 'EnabledExtensions', 'ExtensionTypes', 'ExtensionAutoUpdateEnrollment') {
        $key = "$extensionManager\$subKey"
        if (-not (Test-Path $key)) { continue }
        foreach ($name in (Get-Item $key).GetValueNames() | Where-Object { $_.StartsWith('CodeTwin.Vsix.', [StringComparison]::OrdinalIgnoreCase) }) {
            Remove-ItemProperty $key -Name $name
        }
    }

    if ($vsix) {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path $vsix).Path, $target)
        foreach ($setupPart in 'manifest.json', 'catalog.json', '[Content_Types].xml') {
            Remove-Item -LiteralPath (Join-Path $target $setupPart) -ErrorAction SilentlyContinue
        }

        $manifest = ([xml](Get-Content (Join-Path $target 'extension.vsixmanifest') -Raw)).PackageManifest
        $extension = "$($manifest.Metadata.Identity.Id),$($manifest.Metadata.Identity.Version)"
        foreach ($subKey in 'EnabledExtensions', 'ExtensionTypes') {
            if (-not (Test-Path "$extensionManager\$subKey")) { New-Item "$extensionManager\$subKey" -Force | Out-Null }
        }
        Set-ItemProperty "$extensionManager\EnabledExtensions" -Name $extension -Value "$target\"
        # TcXaeShell 17.0 fills ExtensionTypes itself; 15.0 does not and then skips the extension's pkgdef.
        Set-ItemProperty "$extensionManager\ExtensionTypes" -Name $extension -Value (@($manifest.Assets.Asset.Type | Sort-Object -Unique) -join ';')
    }

    if (Test-Path $previous) { Remove-Item $previous -Recurse -Force }
    # Missing only when uninstalling from a shell CodeTwin was never installed into.
    if (Test-Path $extensionManager) {
        Set-ItemProperty $extensionManager -Name ExtensionsChanged -Type QWord -Value ([DateTime]::UtcNow.ToFileTimeUtc())
    }

    Write-Host ($(if ($vsix) { 'Installed to' } else { 'Uninstalled from' }) + " $target")
}

if (Get-Process TcXaeShell -ErrorAction SilentlyContinue) {
    throw 'Close TcXaeShell first.'
}

if ($Uninstall) {
    # Also cleans up a shell that was uninstalled after CodeTwin was installed into it.
    foreach ($shell in $shells) { Update-Extension $shell $null }
}
else {
    $installed = @($shells | Where-Object { Test-ShellInstalled $_ })
    if (-not $installed) { throw 'TwinCAT XAE Shell (TcXaeShell 15.0 of TwinCAT 4024 or TcXaeShell 17.0 of TwinCAT 4026) is not installed.' }
    # Both VSIX files are located first, so a missing one fails before any shell is changed.
    $installs = foreach ($shell in $installed) { @{ Shell = $shell; Vsix = Find-Vsix $shell } }
    foreach ($install in $installs) { Update-Extension $install.Shell $install.Vsix }
}

# A shell started while this script ran read the extension state before ExtensionsChanged was set.
if (Get-Process TcXaeShell -ErrorAction SilentlyContinue) {
    Write-Warning 'TcXaeShell was started during the installation. Close it completely and start it again to apply the change.'
}
