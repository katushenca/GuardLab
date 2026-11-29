param(
    [string]$Url = "http://localhost:8888/api/health",
    [int]$DelayMilliseconds = 250
)

while ($true) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
    try {
        $response = Invoke-WebRequest -Uri $Url -TimeoutSec 5 -UseBasicParsing
        $version = $response.Headers["X-GuardLab-Version"]
        $line = "$timestamp status=$($response.StatusCode) version=$version"
    }
    catch {
        $line = "$timestamp request_error=$($_.Exception.Message)"
    }

    Write-Host $line
    Start-Sleep -Milliseconds $DelayMilliseconds
}