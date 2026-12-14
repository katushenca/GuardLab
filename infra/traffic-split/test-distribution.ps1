$RequestCount = Get-Random -Minimum 100 -Maximum 201
$DelayMilliseconds = 10
$url = 'http://localhost:8888/api/labs/subscription-price-tampering/offer'

Add-Type -AssemblyName System.Net.Http
$client = New-Object System.Net.Http.HttpClient

$v1 = 0
$v2 = 0
$ok = 0
$notFound = 0
$errors = 0

for ($i = 0; $i -lt $RequestCount; $i++) {
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'

    try {
        $response = $client.GetAsync($url).Result
        $version = $response.Headers.GetValues('X-GuardLab-Version')[0]
        $status = [int]$response.StatusCode

        if ($version -eq '1.0.0') { $v1++ }
        if ($version -eq '2.0.0') { $v2++ }
        if ($status -eq 200) { $ok++ }
        if ($status -eq 404) { $notFound++ }

        Write-Host "$timestamp status=$status responseVersion=$version"
        $response.Dispose()
    }
    catch {
        $errors++
        Write-Host "$timestamp request_error=$($_.Exception.Message)"
    }

    if ($i -lt $RequestCount - 1) {
        Start-Sleep -Milliseconds $DelayMilliseconds
    }
}

$client.Dispose()

Write-Host ''
Write-Host "Всего запросов: $RequestCount"
Write-Host "Версия 1.0.0: $v1 ($([math]::Round($v1 * 100.0 / $RequestCount, 4))%)"
Write-Host "Версия 2.0.0: $v2 ($([math]::Round($v2 * 100.0 / $RequestCount, 4))%)"
Write-Host "HTTP 200: $ok"
Write-Host "HTTP 404: $notFound"
Write-Host "Ошибки соединения: $errors"
