param(
    [string]$Url = "http://localhost:8888/api/health",
    [int]$DelayMilliseconds = 250,
    [int]$CountsRefreshSeconds = 1
)

$lastCountsRefresh = [datetime]::MinValue
$replicaSummary = "replicas=waiting-for-kubectl"

while ($true) {
    $now = Get-Date
    if (($now - $lastCountsRefresh).TotalSeconds -ge $CountsRefreshSeconds) {
        try {
            $podsJson = (& kubectl get pods -n guardlab -l 'app in (guardlab-api,guardlab-api-green)' -o json 2>$null | Out-String)
            if ($LASTEXITCODE -ne 0) { throw "kubectl get pods failed" }
            $pods = $podsJson | ConvertFrom-Json
            $counts = @{
                "1.0.0" = [PSCustomObject]@{ Total = 0; Ready = 0 }
                "2.0.0" = [PSCustomObject]@{ Total = 0; Ready = 0 }
            }

            foreach ($pod in $pods.items) {
                $version = $pod.metadata.labels.version
                if ($counts.ContainsKey($version)) {
                    $counts[$version].Total++
                    $ready = $pod.status.conditions | Where-Object { $_.type -eq "Ready" } | Select-Object -First 1
                    if ($ready.status -eq "True") { $counts[$version].Ready++ }
                }
            }

            $replicaSummary = "replicas 1.0.0=$($counts['1.0.0'].Total) ($($counts['1.0.0'].Ready) Ready), 2.0.0=$($counts['2.0.0'].Total) ($($counts['2.0.0'].Ready) Ready)"
        }
        catch {
            $replicaSummary = "replicas=unavailable ($($_.Exception.Message))"
        }
        $lastCountsRefresh = $now
    }

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
    try {
        $response = Invoke-WebRequest -Uri $Url -TimeoutSec 5 -UseBasicParsing
        $version = $response.Headers["X-GuardLab-Version"]
        $line = "$timestamp status=$($response.StatusCode) responseVersion=$version $replicaSummary"
    }
    catch {
        $line = "$timestamp request_error=$($_.Exception.Message) $replicaSummary"
    }

    Write-Host $line
    Start-Sleep -Milliseconds $DelayMilliseconds
}