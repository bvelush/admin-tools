Invoke-Command -ComputerName REMOTECOMPUTERNAMEHERE -ScriptBlock {
    $UsersWithProfilePath = @{}
    dir "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList" |
        where {$_.name -like "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\S-1-5-21-*"} |
            foreach {
                $UsersWithProfilePath[([System.Security.Principal.SecurityIdentifier]$_.name.split("\")[-1]).Translate( [System.Security.Principal.NTAccount]).Value] = $_.GetValue("ProfileImagePath")}
    $UserToDateMap = @{}            
    foreach ($Name in $UsersWithProfilePath.Keys) {
        $UserToDateMap[$Name] = (dir (join-path $UsersWithProfilePath.$Name ntuser.dat) -Attributes Hidden,Archive,System).LastWriteTime
    }
    $UserToDateMap.GetEnumerator() | Sort-Object -Property Value -Descending
}