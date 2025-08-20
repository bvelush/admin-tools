# PowerShell script to extract Source Network Address from Security Event ID 4625 using Get-EventLog
# Requires Administrator privileges

try {
    # Query Security log for Event ID 4625 (Failed Logon Attempts)
    Write-Host "Querying Security log for Event ID 4625..." -ForegroundColor Yellow
    $events = Get-EventLog -LogName Security -InstanceId 4625 -ErrorAction Stop
    
    Write-Host "Found $($events.Count) Event ID 4625 entries" -ForegroundColor Green
    
    if ($events.Count -eq 0) {
        Write-Host "No Event ID 4625 entries found in the Security log." -ForegroundColor Yellow
        exit
    }
    
    $results = @()
    $counter = 0
    
    foreach ($event in $events) {
        $counter++
        Write-Progress -Activity "Processing events" -Status "Event $counter of $($events.Count)" -PercentComplete (($counter / $events.Count) * 100)
        
        # Parse the message to extract Source Network Address
        $message = $event.Message
        $sourceNetworkAddress = ""
        
        # Look for IP address in the message
        if ($message -match "Source Network Address:\s+(\S+)") {
            $sourceNetworkAddress = $matches[1]
        }
        # Alternative pattern if the above doesn't work
        elseif ($message -match "IpAddress.*?:\s+(\S+)") {
            $sourceNetworkAddress = $matches[1]
        }
        
        # Skip if no valid IP address found or if it's a local address
        if (-not $sourceNetworkAddress -or $sourceNetworkAddress -eq "-" -or $sourceNetworkAddress -eq "::1" -or $sourceNetworkAddress -eq "127.0.0.1") {
            continue
        }
        
        # Extract additional information from message
        $targetUserName = if ($message -match "Target Account Name:\s+(\S+)") { $matches[1] } else { "N/A" }
        $workstationName = if ($message -match "Workstation Name:\s+(\S+)") { $matches[1] } else { "N/A" }
        $logonType = if ($message -match "Logon Type:\s+(\d+)") { $matches[1] } else { "N/A" }
        
        $result = [PSCustomObject]@{
            TimeGenerated = $event.TimeGenerated
            SourceNetworkAddress = $sourceNetworkAddress
            TargetUserName = $targetUserName
            WorkstationName = $workstationName
            LogonType = $logonType
            EventID = $event.EventID
        }
        $results += $result
    }
    
    Write-Progress -Activity "Processing events" -Completed
    
    # Display results
    if ($results.Count -gt 0) {
#        Write-Host "`nDetailed Results:" -ForegroundColor Green
#        $results | Sort-Object TimeGenerated -Descending | Format-Table -AutoSize
        
        # Create enhanced summary with last timestamp
        $summary = $results | Group-Object SourceNetworkAddress | ForEach-Object {
            $lastEvent = $_.Group | Sort-Object TimeGenerated -Descending | Select-Object -First 1
            [PSCustomObject]@{
                IPAddress = $_.Name
                FailedAttempts = $_.Count
                LastAttempt = $lastEvent.TimeGenerated
                TargetUser = $lastEvent.TargetUserName
            }
        } | Sort-Object LastAttempt -Descending
        
        # Show summary
        Write-Host "`nSummary (Sorted by most recent attempt):" -ForegroundColor Yellow
        $summary | Format-Table -AutoSize
        
        # Show top offenders
        Write-Host "`nTop Offenders by Number of Attempts:" -ForegroundColor Cyan
        $summary | Sort-Object FailedAttempts -Descending |  Format-Table -AutoSize
        
        # Export to CSV (optional)
        $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $csvPath = "C:\Temp\FailedLogons_4625_$timestamp.csv"
        $null = New-Item -ItemType Directory -Path "C:\Temp" -Force -ErrorAction SilentlyContinue
        $results | Export-Csv -Path $csvPath -NoTypeInformation
        #Write-Host "`nDetailed results exported to: $csvPath" -ForegroundColor Green
        
        # Export summary to CSV
        $summaryCsvPath = "C:\Temp\FailedLogons_Summary_$timestamp.csv"
        #$summary | Export-Csv -Path $summaryCsvPath -NoTypeInformation
        #Write-Host "Summary exported to: $summaryCsvPath" -ForegroundColor Green
    } else {
        Write-Host "No events with valid Source Network Address found." -ForegroundColor Yellow
    }
}
catch {
    Write-Error "Error accessing Security log: $($_.Exception.Message)"
    Write-Host "Make sure you're running PowerShell as Administrator" -ForegroundColor Red
    Write-Host "If the log is large, try filtering by time with the -After parameter" -ForegroundColor Yellow
}