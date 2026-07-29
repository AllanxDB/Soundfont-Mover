# FL Soundfont Collector
# Scans all fixed drives for .sf2 files and moves or copies them
# into a folder named "FL Soundfonts" on the current user's Desktop.

Add-Type -AssemblyName System.Windows.Forms

$desktop = [Environment]::GetFolderPath("Desktop")
$destination = Join-Path $desktop "FL Soundfonts"
$logFile = Join-Path $destination "Soundfont_Collector_Log.txt"

New-Item -ItemType Directory -Path $destination -Force | Out-Null

$choice = [System.Windows.Forms.MessageBox]::Show(
    "Choose Yes to MOVE all .sf2 files.`nChoose No to COPY them instead.`n`nMoving files may cause programs that use their original locations to lose track of them.",
    "FL Soundfont Collector",
    [System.Windows.Forms.MessageBoxButtons]::YesNoCancel,
    [System.Windows.Forms.MessageBoxIcon]::Warning
)

if ($choice -eq [System.Windows.Forms.DialogResult]::Cancel) {
    exit
}

$mode = if ($choice -eq [System.Windows.Forms.DialogResult]::Yes) { "Move" } else { "Copy" }

"FL Soundfont Collector Log" | Set-Content -Path $logFile
"Started: $(Get-Date)" | Add-Content -Path $logFile
"Mode: $mode" | Add-Content -Path $logFile
"Destination: $destination" | Add-Content -Path $logFile
"" | Add-Content -Path $logFile

function Get-UniqueDestinationPath {
    param(
        [string]$Folder,
        [string]$FileName
    )

    $candidate = Join-Path $Folder $FileName

    if (-not (Test-Path -LiteralPath $candidate)) {
        return $candidate
    }

    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($FileName)
    $extension = [System.IO.Path]::GetExtension($FileName)
    $counter = 1

    do {
        $candidate = Join-Path $Folder "$baseName ($counter)$extension"
        $counter++
    } while (Test-Path -LiteralPath $candidate)

    return $candidate
}

$drives = Get-CimInstance Win32_LogicalDisk |
    Where-Object { $_.DriveType -eq 3 -and $_.DeviceID } |
    Select-Object -ExpandProperty DeviceID

$totalFound = 0
$totalCompleted = 0
$totalSkipped = 0
$totalErrors = 0

foreach ($drive in $drives) {
    Write-Host "Scanning $drive\" -ForegroundColor Cyan

    try {
        $files = Get-ChildItem -LiteralPath "$drive\" -Filter "*.sf2" -File -Recurse -Force -ErrorAction SilentlyContinue
    }
    catch {
        "ERROR scanning $drive\: $($_.Exception.Message)" | Add-Content -Path $logFile
        $totalErrors++
        continue
    }

    foreach ($file in $files) {
        $totalFound++

        # Do not process files that are already in the destination folder.
        if ($file.FullName.StartsWith($destination, [System.StringComparison]::OrdinalIgnoreCase)) {
            $totalSkipped++
            continue
        }

        $targetPath = Get-UniqueDestinationPath -Folder $destination -FileName $file.Name

        try {
            if ($mode -eq "Move") {
                Move-Item -LiteralPath $file.FullName -Destination $targetPath -Force -ErrorAction Stop
                "MOVED: $($file.FullName) -> $targetPath" | Add-Content -Path $logFile
            }
            else {
                Copy-Item -LiteralPath $file.FullName -Destination $targetPath -Force -ErrorAction Stop
                "COPIED: $($file.FullName) -> $targetPath" | Add-Content -Path $logFile
            }

            $totalCompleted++
        }
        catch {
            "ERROR: $($file.FullName) | $($_.Exception.Message)" | Add-Content -Path $logFile
            $totalErrors++
        }
    }
}

"" | Add-Content -Path $logFile
"Finished: $(Get-Date)" | Add-Content -Path $logFile
"Found: $totalFound" | Add-Content -Path $logFile
"Completed: $totalCompleted" | Add-Content -Path $logFile
"Skipped: $totalSkipped" | Add-Content -Path $logFile
"Errors: $totalErrors" | Add-Content -Path $logFile

$resultMessage = @"
Finished!

Mode: $mode
Found: $totalFound
Completed: $totalCompleted
Skipped: $totalSkipped
Errors: $totalErrors

Folder:
$destination

A detailed log was saved inside the folder.
"@

[System.Windows.Forms.MessageBox]::Show(
    $resultMessage,
    "FL Soundfont Collector",
    [System.Windows.Forms.MessageBoxButtons]::OK,
    [System.Windows.Forms.MessageBoxIcon]::Information
) | Out-Null

Start-Process explorer.exe $destination
