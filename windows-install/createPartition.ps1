$ErrorActionPreference = "Stop"
$RecoverySizeGB = 3
$RecoveryLetter = "R"
$WorkDir = "$env:TEMP\AlpineRecovery"
# {c12a7328-f81f-11d2-ba4b-00a0c93ec93b} specifically means "EFI System Partition".
$EspType = "{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}"
# Speed up Invoke-WebRequest in Windows PowerShell by disabling its frequent console progress bar updates.
$ProgressPreference = "SilentlyContinue"

# Shrink windows partition, leaving unallocated space
$osPartition = Get-Partition -DriveLetter C
$newSize = $osPartition.Size - ($RecoverySizeGB * 1GB)
Resize-Partition -DriveLetter C -Size $newSize

# Find which disk has partition C on it
$disk = Get-Disk -Number $osPartition.DiskNumber

# Make new EFI partition, UEFI looks for these to boot from
$recovery = New-Partition `
    -DiskNumber $disk.Number `
    -Size ($RecoverySizeGB * 1GB) `
    -GptType $EspType `
    -DriveLetter $RecoveryLetter

# Format new partition and name it
Format-Volume `
    -DriveLetter $RecoveryLetter `
    -FileSystem FAT32 `
    -NewFileSystemLabel "ALPINE_RECOVERY" `
    -Confirm:$false | Out-Null

# Download Alpine ISO
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
$IsoPath = Join-Path $WorkDir "alpine-standard.iso"
$BaseUrl = "https://dl-cdn.alpinelinux.org/alpine/latest-stable/releases/x86_64/"
$html = (Invoke-WebRequest -Uri $BaseUrl -UseBasicParsing).Content
$match = [regex]::Match($html, 'href="(alpine-standard-[0-9.]+-x86_64\.iso)"')
if (-not $match.Success) {
    throw "Could not find an alpine-standard x86_64 ISO link at $BaseUrl"
}
$IsoUrl = $BaseUrl + $match.Groups[1].Value
Write-Host "Resolved ISO URL: $IsoUrl"
Invoke-WebRequest -Uri $IsoUrl -OutFile $IsoPath

# Mount ISO
$iso = Mount-DiskImage -ImagePath $IsoPath -PassThru

try {
    # Get the drive letter Windows assgined the mounted ISO
    $isoVolume = $iso | Get-Volume
    $isoLetter = $isoVolume.DriveLetter
    $sourceArg = "`"${isoLetter}:`""
    $destArg   = "`"${RecoveryLetter}:`""

    # Copy BOOT.EFI and initramfs to the new recovery partition from the ISO
    Start-Process robocopy.exe `
        -ArgumentList @($sourceArg, $destArg, "/E", "/COPY:DAT") `
        -Wait `
        -NoNewWindow | Out-Null
}
finally {
    # Unmount ISO
    Dismount-DiskImage -ImagePath $isoPath | Out-Null
}