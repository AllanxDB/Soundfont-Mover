# FL Soundfont Collector
# Scans all fixed drives for .sf2 files and moves or copies them into:
# Desktop\FL Soundfonts\<Original Folder Name>\
#
# Example:
# C:\Users\Allan\Downloads\SoundfontFolder\Piano.sf2
# becomes:
# Desktop\FL Soundfonts\SoundfontFolder\Piano.sf2

Add-Type -AssemblyName System.Windows.Forms

$desktop = [Environment]::GetFolderPath("Desktop")
$destinationRoot = Join-Path $desktop "FL Soundfonts"
$logFile = Join-Path $destinationRoot "Soundfont_Collector_Log.txt"

New-Item -ItemType Directory -Path $destinationRoot -Force | Out-Null

$choice = [System.Windows.Forms.MessageBox]::Show(
    "Choose Yes to MOVE all .sf2 files.`nChoose No to COPY them instead.`n`nFiles will be grouped by the name of the folder they were found in.`n`nMoving files may cause programs that use their original locations to lose track of them.",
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
"Destination: $destinationRoot" | Add-Content -Path $logFile
"Folder layout: FL Soundfonts\<Original Parent Folder Name>\<Soundfont File>" | Add-Content -Path $logFile
"" | Add-Content -Path $logFile

function Get-SafeFolderName {
    param(
        [string]$FolderName,
        [string]$FallbackName
    )

    if ([string]::IsNullOrWhiteSpace($FolderName)) {
        $FolderName = $FallbackName
    }

    foreach ($invalidChar in [System.IO.Path]::GetInvalidFileNameChars()) {
        $FolderName = $FolderName.Replace($invalidChar, "_")
    }

    $FolderName = $FolderName.Trim().TrimEnd(".")

    if ([string]::IsNullOrWhiteSpace($FolderName)) {
        return $FallbackName
    }

    return $FolderName
}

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

        # Do not process files already inside FL Soundfonts.
        if ($file.FullName.StartsWith($destinationRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
            $totalSkipped++
            continue
        }

        # Keep only the immediate parent folder name, not the full original path.
        $parentFolderName = Split-Path -Path $file.DirectoryName -Leaf

        # Files placed directly in a drive root use a readable fallback folder.
        $driveLetter = $file.PSDrive.Name
        $fallbackFolderName = "Drive_$driveLetter"
        $safeParentFolderName = Get-SafeFolderName -FolderName $parentFolderName -FallbackName $fallbackFolderName

        $destinationFolder = Join-Path $destinationRoot $safeParentFolderName
        New-Item -ItemType Directory -Path $destinationFolder -Force | Out-Null

        $targetPath = Get-UniqueDestinationPath -Folder $destinationFolder -FileName $file.Name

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
$destinationRoot

Soundfonts were grouped by their original parent folder names.
A detailed log was saved inside the folder.
"@

[System.Windows.Forms.MessageBox]::Show(
    $resultMessage,
    "FL Soundfont Collector",
    [System.Windows.Forms.MessageBoxButtons]::OK,
    [System.Windows.Forms.MessageBoxIcon]::Information
) | Out-Null

Start-Process explorer.exe $destinationRoot
