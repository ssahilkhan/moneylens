# PDF Features Backup Script
# Run this to save PDF-related files to a timestamped backup folder

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$backupDir = "E:\PROJECTS\Money_tracker_app\pdf_backup_$timestamp"
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

Write-Host "Backing up PDF features to: $backupDir"

# Backend files
$backendFiles = @(
    "E:\PROJECTS\Money_tracker_app\moneylens\backend\services\pdfService.js",
    "E:\PROJECTS\Money_tracker_app\moneylens\backend\routes\pdf.js"
)

foreach ($f in $backendFiles) {
    if (Test-Path $f) {
        $rel = $f -replace '.*moneylens\\', ''
        $dest = Join-Path $backupDir $rel
        $parent = Split-Path $dest -Parent
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
        Copy-Item -Path $f -Destination $dest
        Write-Host "  Saved: $rel"
    }
}

# Flutter files
$flutterFiles = @(
    "E:\PROJECTS\Money_tracker_app\moneylens\lib\services\pdf_service.dart",
    "E:\PROJECTS\Money_tracker_app\moneylens\lib\screens\reports\reports_screen.dart"
)

foreach ($f in $flutterFiles) {
    if (Test-Path $f) {
        $rel = $f -replace '.*moneylens\\', ''
        $dest = Join-Path $backupDir $rel
        $parent = Split-Path $dest -Parent
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
        Copy-Item -Path $f -Destination $dest
        Write-Host "  Saved: $rel"
    }
}

Write-Host ""
Write-Host "Backup complete! Files saved to: $backupDir"
Write-Host ""
Write-Host "To restore from this backup, copy files back:"
Write-Host "  Copy-Item -Path '$backupDir\*' -Destination 'E:\PROJECTS\Money_tracker_app\moneylens\' -Recurse -Force"
