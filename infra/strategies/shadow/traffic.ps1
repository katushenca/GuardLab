param(
    [string]$Url = "http://localhost:8888/api/labs",
    [int]$DelayMilliseconds = 500
)

while ($true) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
    try {
        $response = Invoke-WebRequest -Uri $Url -TimeoutSec 5 -UseBasicParsing
        $version = [string]$response.Headers["X-GuardLab-Version"]
        Write-Host "$timestamp clientStatus=$($response.StatusCode) clientVersion=$version (shadow response is ignored)"
    }
    catch {
        Write-Host "$timestamp request_error=$($_.Exception.Message)"
    }
    Start-Sleep -Milliseconds $DelayMilliseconds
}