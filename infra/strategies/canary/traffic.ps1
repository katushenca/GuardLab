param(
    [string]$Url = "http://localhost:8888/api/health",
    [int]$DelayMilliseconds = 100,
    [int]$SummaryWindowSeconds = 10
)

$windowStart = Get-Date
$counts = @{ "1.0.0" = 0; "2.0.0" = 0; other = 0; errors = 0 }

while ($true) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
    try {
        $response = Invoke-WebRequest -Uri $Url -TimeoutSec 5 -UseBasicParsing
        $version = [string]$response.Headers["X-GuardLab-Version"]
        if ($counts.ContainsKey($version)) { $counts[$version]++ } else { $counts.other++ }
        Write-Host "$timestamp status=$($response.StatusCode) responseVersion=$version"
    }
    catch {
        $counts.errors++
        Write-Host "$timestamp request_error=$($_.Exception.Message)"
    }

    if (((Get-Date) - $windowStart).TotalSeconds -ge $SummaryWindowSeconds) {
        $total = $counts["1.0.0"] + $counts["2.0.0"] + $counts.other
        if ($total -gt 0) {
            $v1Percent = [math]::Round(100 * $counts["1.0.0"] / $total, 1)
            $v2Percent = [math]::Round(100 * $counts["2.0.0"] / $total, 1)
            Write-Host "--- last $SummaryWindowSeconds s: requests=$total v1.0.0=$($counts['1.0.0']) ($v1Percent%), v2.0.0=$($counts['2.0.0']) ($v2Percent%), errors=$($counts.errors) ---"
        }
        $counts = @{ "1.0.0" = 0; "2.0.0" = 0; other = 0; errors = 0 }
        $windowStart = Get-Date
    }

    Start-Sleep -Milliseconds $DelayMilliseconds
}