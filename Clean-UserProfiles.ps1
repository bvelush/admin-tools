# RDS User Profile Cleanup Script
# Purpose: Clean up specified user profile directories by moving data to a backup location
# Requirements: Run as Administrator
# Notes: Preserves all file permissions and never deletes data - always moves it

param(
    [string]$UsersRoot = "C:\Users",
    [string]$BackupRoot = "c:\BAU",
    [string]$ProfileList = ""
)

# ============================================================================
# CONFIGURATION
# ============================================================================

# Root folder containing user profiles
$RootFolder = $UsersRoot

# Backup location where cleaned data will be moved
$BackupLocation = $BackupRoot

# List of subdirectories within each user profile to clean up (move all data)
$SubfoldersToClean = @(
    "AppData\Local\Temp",
    "AppData\Local\Microsoft\Windows\Temporary Internet Files",
    "AppData\Local\Microsoft\Windows\INetCache",
    "AppData\Local\Microsoft\Windows\WebCache",
    "AppData\Local\CrashDumps",
    "AppData\Local\Microsoft\Windows\Explorer",
    "AppData\Roaming\Microsoft\Windows\Recent", 
    "Downloads"
)

# List of subdirectories to clean up based on last access time (30+ days old)
# Files older than 30 days will be moved with folder structure preserved
$SubfoldersToClean30d = @(
    "Desktop",
    "Downloads",
    "Documents"
)

# Number of days to use as threshold for file age-based cleanup
$DaysThreshold = 30

# ============================================================================
# FUNCTIONS
# ============================================================================

function Write-Header {
    param([string]$Message)
    Write-Host "`n$(('=' * 80))" -ForegroundColor Cyan
    Write-Host $Message -ForegroundColor Cyan
    Write-Host "$(('=' * 80))`n" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[+] $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "[!] $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "[✗] $Message" -ForegroundColor Red
}

function Test-AdminPrivileges {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-UserProfiles {
    param(
        [string]$RootPath,
        [string]$FilterList = ""
    )
    
    $profiles = @()
    
    if (-not (Test-Path $RootPath)) {
        Write-Error "Root folder does not exist: $RootPath"
        return $profiles
    }
    
    # Get all directories in the root, excluding system profiles
    $systemProfiles = @("Public", "Default", "Default User", "All Users")
    
    try {
        $items = Get-ChildItem -Path $RootPath -Directory -ErrorAction Stop
        $profiles = $items | Where-Object { $_.Name -notin $systemProfiles }
        
        # Filter by list if provided
        if ($FilterList -ne "") {
            # Parse the filter list (comma-separated, case-insensitive)
            $filterArray = @($FilterList -split ',' | ForEach-Object { $_.Trim().ToLower() })
            
            $profiles = $profiles | Where-Object {
                $profileName = $_.Name.ToLower()
                $filterArray -contains $profileName
            }
        }
    }
    catch {
        Write-Error "Error reading root folder: $_"
    }
    
    return $profiles
}

function Move-ProfileData {
    param(
        [string]$SourcePath,
        [string]$DestinationPath,
        [string]$UserProfileName
    )
    
    if (-not (Test-Path $SourcePath)) {
        Write-Warning "Source path does not exist: $SourcePath"
        return $false
    }
    
    try {
        # Create backup directory structure if it doesn't exist
        $backupPath = Join-Path (Join-Path $BackupLocation $UserProfileName) $DestinationPath
        $backupParent = Split-Path -Parent $backupPath
        
        if (-not (Test-Path $backupParent)) {
            New-Item -ItemType Directory -Path $backupParent -Force | Out-Null
            Write-Success "Created backup directory: $backupParent"
        }
        
        # Get items to move
        $items = Get-ChildItem -Path $SourcePath -Force -ErrorAction SilentlyContinue
        
        if ($items.Count -eq 0) {
            Write-Warning "No items found in: $SourcePath"
            return $false
        }
        
        $itemCount = 0
        
        foreach ($item in $items) {
            $sourceItem = $item.FullName
            $destItem = Join-Path $backupPath $item.Name
            
            try {
                # Ensure the destination parent directory exists
                $destParentDir = Split-Path -Parent $destItem
                if (-not (Test-Path $destParentDir)) {
                    New-Item -ItemType Directory -Path $destParentDir -Force | Out-Null
                }
                
                # Move-Item with -Force preserves permissions
                Move-Item -Path $sourceItem -Destination $destItem -Force -ErrorAction Stop
                $itemCount++
                Write-Host "  Moved: $($item.Name)" -ForegroundColor Gray
            }
            catch {
                Write-Warning "Failed to move item '$($item.Name)': $_"
            }
        }
        
        if ($itemCount -gt 0) {
            Write-Success "Moved $itemCount item(s) from: $SourcePath"
            return $true
        }
        else {
            Write-Warning "No items successfully moved from: $SourcePath"
            return $false
        }
    }
    catch {
        Write-Error "Error during data move: $_"
        return $false
    }
}

function Move-OldFiles {
    param(
        [string]$SourcePath,
        [string]$RelativePath,
        [string]$UserProfileName,
        [int]$Days
    )
    
    if (-not (Test-Path $SourcePath)) {
        Write-Warning "Source path does not exist: $SourcePath"
        return 0
    }
    
    $cutoffDate = (Get-Date).AddDays(-$Days)
    $movedCount = 0
    
    try {
        # Get all items recursively
        $items = Get-ChildItem -Path $SourcePath -Force -Recurse -ErrorAction SilentlyContinue
        
        # Separate files and directories
        $files = $items | Where-Object { $_.PSIsContainer -eq $false }
        $directories = $items | Where-Object { $_.PSIsContainer -eq $true }
        
        # Process files first (oldest files to preserve directory structure)
        foreach ($file in $files) {
            $lastAccessTime = $file.LastAccessTime
            
            # Check if file is older than threshold
            if ($lastAccessTime -lt $cutoffDate) {
                try {
                    # Calculate relative path from source
                    $fileRelativePath = $file.FullName.Substring($SourcePath.Length).TrimStart("\", "/")
                    $backupPath = Join-Path (Join-Path (Join-Path $BackupLocation $UserProfileName) $RelativePath) $fileRelativePath
                    $backupParent = Split-Path -Parent $backupPath
                    
                    # Create backup directory structure
                    if (-not (Test-Path $backupParent)) {
                        New-Item -ItemType Directory -Path $backupParent -Force | Out-Null
                    }
                    
                    # Move file
                    Move-Item -Path $file.FullName -Destination $backupPath -Force -ErrorAction Stop
                    $movedCount++
                    Write-Host "  Moved (30d`+): $fileRelativePath" -ForegroundColor Gray
                }
                catch {
                    Write-Warning "Failed to move file '$($file.Name)': $_"
                }
            }
        }
        
        # Remove empty directories from source
        $allDirs = Get-ChildItem -Path $SourcePath -Force -Recurse -Directory -ErrorAction SilentlyContinue | Sort-Object -Property FullName -Descending
        
        foreach ($dir in $allDirs) {
            $dirContents = @(Get-ChildItem -Path $dir.FullName -Force -ErrorAction SilentlyContinue)
            if ($dirContents.Count -eq 0) {
                try {
                    Remove-Item -Path $dir.FullName -Force -ErrorAction Stop
                    Write-Host "  Removed empty directory: $($dir.Name)" -ForegroundColor Gray
                }
                catch {
                    # Silently ignore - might be locked
                }
            }
        }
        
    }
    catch {
        Write-Error "Error during age-based file move: $_"
    }
    
    return $movedCount
}

function Clean-UserProfile {
    param(
        [string]$UserProfilePath,
        [string]$UserProfileName
    )
    
    Write-Host "`nCleaning profile: $UserProfileName" -ForegroundColor Cyan
    Write-Host "$(('-' * 80))"
    
    $cleanedCount = 0
    
    # Process folders with complete cleanup (move all data)
    foreach ($subfolder in $SubfoldersToClean) {
        $fullPath = Join-Path $UserProfilePath $subfolder
        
        if (Test-Path $fullPath) {
            Write-Host "Processing (all): $subfolder"
            
            if (Move-ProfileData -SourcePath $fullPath -DestinationPath $subfolder -UserProfileName $UserProfileName) {
                $cleanedCount++
            }
        }
        else {
            Write-Warning "Subfolder does not exist: $subfolder"
        }
    }
    
    # Process folders with age-based cleanup
    foreach ($subfolder in $SubfoldersToClean30d) {
        $fullPath = Join-Path $UserProfilePath $subfolder
        
        if (Test-Path $fullPath) {
            Write-Host "Processing (30d`+ age): $subfolder"
            
            $movedFiles = Move-OldFiles -SourcePath $fullPath -RelativePath $subfolder -UserProfileName $UserProfileName -Days $DaysThreshold
            
            if ($movedFiles -gt 0) {
                Write-Success "Moved $movedFiles old file(s) from: $subfolder"
                $cleanedCount++
            }
            else {
                Write-Warning "No files older than $DaysThreshold days found in: $subfolder"
            }
        }
        else {
            Write-Warning "Subfolder does not exist: $subfolder"
        }
    }
    
    return $cleanedCount
}

# ============================================================================
# MAIN SCRIPT
# ============================================================================

function Main {
    Write-Header "RDS User Profile Cleanup Script"
    
    # Validate admin privileges
    if (-not (Test-AdminPrivileges)) {
        Write-Error "This script must be run as Administrator"
        exit 1
    }
    Write-Success "Running with Administrator privileges"
    
    # Display configuration
    Write-Host "Configuration:" -ForegroundColor Cyan
    Write-Host "  Users Root: $RootFolder"
    Write-Host "  Backup Location: $BackupLocation"
    Write-Host "  Subfolders to clean (all data): $($SubfoldersToClean.Count)"
    Write-Host "  Subfolders to clean (30`+ days): $($SubfoldersToClean30d.Count)"
    Write-Host "  Age threshold: $DaysThreshold days`n"
    
    # Create backup root if it doesn't exist
    if (-not (Test-Path $BackupLocation)) {
        try {
            New-Item -ItemType Directory -Path $BackupLocation -Force | Out-Null
            Write-Success "Created backup root directory: $BackupLocation"
        }
        catch {
            Write-Error "Failed to create backup directory: $_"
            exit 1
        }
    }
    
    # Get user profiles
    Write-Host "Scanning for user profiles..." -ForegroundColor Cyan
    if ($ProfileList -ne "") {
        Write-Host "  Filter: $ProfileList"
    }
    $userProfiles = Get-UserProfiles -RootPath $RootFolder -FilterList $ProfileList
    
    if ($userProfiles.Count -eq 0) {
        Write-Warning "No user profiles found to clean"
        exit 0
    }
    
    Write-Success "Found $($userProfiles.Count) user profile(s)"
    Write-Host ""
    
    # Process each user profile
    $totalCleaned = 0
    $successCount = 0
    
    foreach ($profile in $userProfiles) {
        $profileName = $profile.Name
        $profilePath = $profile.FullName
        
        $cleanedDirs = Clean-UserProfile -UserProfilePath $profilePath -UserProfileName $profileName
        
        if ($cleanedDirs -gt 0) {
            $totalCleaned += $cleanedDirs
            $successCount++
        }
    }
    
    # Summary
    Write-Header "Cleanup Summary"
    Write-Host "Profiles processed: $($userProfiles.Count)"
    Write-Host "Profiles with data moved: $successCount"
    Write-Host "Total directory groups cleaned: $totalCleaned"
    Write-Host "Backup location: $BackupLocation"
    Write-Success "Cleanup completed successfully"
}

# Run main function
Main
