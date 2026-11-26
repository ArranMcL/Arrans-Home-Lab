
# User Confirmation
:confirm while($true){
    $userConfirmation = (Read-Host "Do you acknoledge that running this script will wipe your device? (y/n)").Trim().ToLower()
    switch($userConfirmation){
        "y" {break confirm}
        "n" {exit 1}
        default { Write-Host "Please enter 'y' or 'n'." }
    }
}

# Setup
$ErrorActionPreference = "Stop"
$RecoverySize = 3GB
$RecoveryLetter = "R"
$IsoPath = Join-Path $PSScriptRoot "alpine-standard.iso"

# {c12a7328-f81f-11d2-ba4b-00a0c93ec93b} is the ID for an EFI partition
$EFI = "{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}"

# Shrink windows partition, leaving unallocated space
$osPartition = Get-Partition -DriveLetter C
$newSize = $osPartition.Size - $RecoverySize
Resize-Partition -DriveLetter C -Size $newSize

Write-Host "C: Shrunk Successfully!"

# Find which disk has partition C on it
$disk = Get-Disk -Number $osPartition.DiskNumber

# Make new EFI partition, UEFI looks for these to boot from
$recovery = New-Partition -DiskNumber $disk.Number -Size $RecoverySize -GptType $EFI -DriveLetter $RecoveryLetter
Write-Host "R: Created!"

# Format new partition and name it
Format-Volume -DriveLetter $RecoveryLetter -FileSystem FAT32 -NewFileSystemLabel "ALPINE_RECOVERY" Confirm:$false
Write-Host "R: Formatted!"

#Download latest Alpine linux (Will come with custom ISO later)
$BaseUrl = "https://dl-cdn.alpinelinux.org/alpine/latest-stable/releases/x86_64/"
$html = (Invoke-WebRequest -Uri $BaseUrl -UseBasicParsing).Content
$match = [regex]::Match($html, 'href="(alpine-standard-[0-9.]+-x86_64\.iso)"')
if (-not $match.Success) {
    throw "Could not find an alpine-standard x86_64 ISO link at $BaseUrl"
}
$IsoUrl = $BaseUrl + $match.Groups[1].Value
Invoke-WebRequest -Uri $IsoUrl -OutFile $IsoPath
Write-Host "ISO Downloaded!"

# Mount ISO
$iso = Mount-DiskImage -ImagePath $IsoPath -PassThru

Write-Host "ISO Mounted Successfully!"

# Get the drive letter Windows assgined the mounted ISO
$isoVolume = $iso | Get-Volume
$isoLetter = $isoVolume.DriveLetter
# Format them for fussy robocopy
$sourceArg = '"' + $isoLetter + ':"'
$destArg   = '"' + $RecoveryLetter + ':"'

# Copy ISO to Recovery
Start-Process robocopy.exe -ArgumentList @($sourceArg, $destArg, "/E", "/COPY:DAT") -Wait -NoNewWindow

# Unmount ISO
Dismount-DiskImage -ImagePath $isoPath | Out-Null

# Get the text output of firmware boot entries
$text = bcdedit /enum firmware

# Loop through each line and grab the first GUID after an identifier line
$guid = $null
foreach ($line in $text) {

# Will add back later, wasn't working as intended

}

# Restart
Restart-Computer -Force