param(
    [string]$Url = "http://localhost:8888/api/health",
    [int]$DelayMilliseconds = 500
)

while ($true) {
    foreach ($audience in @("employee", "non-employee")) {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
        try {
            $headers = @{ "X-GuardLab-Audience" = $audience }
            $response = Invoke-WebRequest -Uri $Url -Headers $headers -TimeoutSec 5 -UseBasicParsing
            $version = [string]$response.Headers["X-GuardLab-Version"]
            Write-Host "$timestamp audience=$audience status=$($response.StatusCode) responseVersion=$version"
        }
        catch {
            Write-Host "$timestamp audience=$audience request_error=$($_.Exception.Message)"
        }
    }
    Start-Sleep -Milliseconds $DelayMilliseconds
}