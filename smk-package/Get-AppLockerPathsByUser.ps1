function Get-UserFromSid($sid) {
    # Create a SecurityIdentifier object
    $objSID = New-Object System.Security.Principal.SecurityIdentifier($sid)

    # Translate the SID to a username
    $objUser = $objSID.Translate([System.Security.Principal.NTAccount])

    # Output the username
    return $objUser.Value
}

# Write-Output "S-1-5-18: $(Get-UserFromSid -sid 'S-1-5-18')"
# Write-Output "S-1-5-19: $(Get-UserFromSid -sid 'S-1-5-19')"
# Write-Output "S-1-5-20: $(Get-UserFromSid -sid 'S-1-5-20')"
# S-1-5-18: NT AUTHORITY\SYSTEM
# S-1-5-19: NT AUTHORITY\LOCAL SERVICE
# S-1-5-20: NT AUTHORITY\NETWORK SERVICE

$events = Get-WinEvent -LogName "Microsoft-Windows-Applocker/EXE and DLL" | Where-Object { ($_.Id -eq 8003) -or ($_.Id -eq 8004) }
# $events = Get-WinEvent -LogName "Microsoft-Windows-Applocker/MSI and Script" | Where-Object { ($_.Id -ne  8005) }
# $events = Get-WinEvent -LogName "Microsoft-Windows-Applocker/Packaged app-Deployment" | Where-Object { ($_.Id -eq  8023) } # doesnt work, properties are different at 8026 Event ID
# $events = Get-WinEvent -LogName "Microsoft-Windows-Applocker/Packaged app-Execution" | Where-Object { ($_.Id -eq  8020) }

# $user_paths is a composite dictionary, key is unique user, value is another collection of all paths that was executed by that usre
$user_paths = @{}
foreach ($evt in $events) {
    $user_sid = $evt.Properties[7].Value # .Properties[7] is the SID of the user that attempts to execute
    $user_name = Get-UserFromSid -sid $user_sid
    $user_key = $user_name
    $executable = $evt.Properties[10].Value # .Properties[10] is the name of the executable
    if ($user_paths.ContainsKey($user_key)) {
        $val = $user_paths[$user_key]
        if (-not $val.ContainsKey($executable)) {
            $val.Add($executable, $evt)
        }
    }
    else {
        $val = @{}
        $val.Add($executable, $evt)
        $user_paths.Add($user_key, $val)
    }
}


foreach ($user_key in $user_paths.Keys) {
    $evt = @($user_paths[$user_key].Values)[0] # take the first element of the collection
    $sid = $evt.Properties[7].Value
    Write-Output "==================== $user_key (SID: $sid) ======================"
    foreach ($path in $user_paths[$user_key]) {
        Write-Output $path.keys
    }
}
