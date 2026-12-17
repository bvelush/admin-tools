# show-logon-message.ps1
# Version 2.0 - Self-initializing version

# Create user-specific application directory if it doesn't exist
$userFolder = "$env:APPDATA\LogonMessage"
if (-not (Test-Path $userFolder)) {
    New-Item -Path $userFolder -ItemType Directory -Force | Out-Null
}

# Check for existing preference file
$prefPath = "$userFolder\disable.flag"
if (Test-Path $prefPath) { exit }

# Generate HTML content with embedded initialization
$htmlContent = @"
<!DOCTYPE html>
<html>
<head>
    <title>Welcome Message</title>
    <style>
        body { 
            margin: 0; 
            padding: 20px;
            font-family: Arial, sans-serif;
            background-color: #f0f0f0;
        }
        .container {
            max-width: 600px;
            margin: 50px auto;
            background: white;
            padding: 30px;
            border-radius: 5px;
            box-shadow: 0 0 10px rgba(0,0,0,0.1);
        }
        button {
            padding: 8px 20px;
            margin-top: 15px;
            cursor: pointer;
        }
    </style>
    <script>
        // Auto-close if preference exists
        if (localStorage.getItem('dontShowAgain')) {
            window.close();
        }

        function setPreference() {
            if (document.getElementById('dontShowAgain').checked) {
                // Set browser storage
                localStorage.setItem('dontShowAgain', 'true');
                
                // Create flag file through PowerShell
                window.open('powershell -ExecutionPolicy Bypass -Command "New-Item -Path ''$env:APPDATA\LogonMessage\disable.flag'' -Force"');
            }
            window.close();
        }
    </script>
</head>
<body>
    <div class="container">
        <h1>Welcome to Our Remote Desktop Service</h1>
        <p>Important security reminders and usage guidelines...</p>
        
        <label>
            <input type="checkbox" id="dontShowAgain">
            Don't show this message at logon
        </label>
        <br>
        <button onclick="setPreference()">Acknowledge</button>
    </div>
</body>
</html>
"@

# Create temporary HTML file
$tempHtml = "$env:TEMP\logon_message_$([guid]::NewGuid()).html"
$htmlContent | Out-File $tempHtml -Force

# Launch Chrome in restricted mode
$chromeArgs = @(
    "--app=file:///$tempHtml",
    "--window-size=800,600",
    "--window-position=center",
    "--no-first-run",
    "--no-default-browser-check"
) -join ' '

Start-Process "chrome.exe" -ArgumentList $chromeArgs