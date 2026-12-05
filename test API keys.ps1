####################
# Google AI Studio #
####################

# Test
$apiKey = "xxxxxxxx"
#$model  = "gemini-flash-latest"
$model  = "gemini-3.6-flash"
$uri    = "https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent"

$headers = @{"X-goog-api-key" = $apiKey}
$body = @{contents = @(@{parts = @(@{ text = "How many 9s are from 1 to 100?" })})} | ConvertTo-Json -Depth 5

$response = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -ContentType "application/json" -Body $body
$response.candidates[0].content.parts[0].text


# list models
(Invoke-RestMethod -Uri "https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey").models | Select-Object -ExpandProperty name

# Verify on working models:
$headers = @{ "X-goog-api-key" = $apiKey }
$body = @{contents = @(@{parts = @(@{ text = "Reply OK" })})} | ConvertTo-Json -Depth 5
$candidates = (Invoke-RestMethod -Uri "https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey").models | Select-Object -ExpandProperty name

foreach ($m in $candidates) {
    $uri = "https://generativelanguage.googleapis.com/v1beta/${m}:generateContent"
    try {
        Write-Host "-------- $m -------- " -ForegroundColor white
        $res = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -ContentType "application/json" -Body $body -TimeoutSec 20
        $text = $res.candidates[0].content.parts[0].text.Trim()
        Write-Host "$m -> SUCCESS: $text" -ForegroundColor Green
    }
    catch {
        Write-Host "$m -> FAILED: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}



##############
# OpenRouter #
##############

# Fetch a reply:

$key = "sk-or-v1-xxxxxxxx"
$body = @{
  model = "nvidia/nemotron-3.5-super-vl:free"
  messages = @(@{ role = "user"; content = "How many r's are in the word 'strawberry?'" })
} | ConvertTo-Json -Depth 5
Invoke-RestMethod -Uri "https://openrouter.ai/api/v1/chat/completions" `
  -Method Post -ContentType "application/json" -Body $body `
  -Headers @{ Authorization = "Bearer $key" }
Invoke-RestMethod https://openrouter.ai/api/v1/key -Headers @{Authorization="Bearer $key"} | ConvertTo-Json -Depth 5



######################################
# Verify on the state of several keys:
######################################

$keys = [ordered]@{
    "barak810"	= "sk-or-v1-xxxxxxxx"
    "barak811"	= "sk-or-v1-xxxxxxxx"
    "barak812"	= "sk-or-v1-xxxxxxxx"
    "barak813"	= "sk-or-v1-xxxxxxxx"
    "barak814"	= "sk-or-v1-xxxxxxxx"
    "barak815"	= "sk-or-v1-xxxxxxxx"
    "barak816"	= "sk-or-v1-xxxxxxxx"
    "barak817"	= "sk-or-v1-xxxxxxxx"
    "barak818"	= "sk-or-v1-xxxxxxxx"
}

$uri = "https://openrouter.ai/api/v1/key"

$results = foreach ($name in $keys.Keys) {

    $key = $keys[$name]
    $stage = "API request"

    try {
        $response = Invoke-RestMethod -Uri "https://openrouter.ai/api/v1/key" -ErrorAction Stop
            -Headers @{ Authorization = "Bearer $key" }
        $stage = "Response processing"
        $data = $response.data
        $quota = $data.free_model_daily_requests

        if ($null -eq $data) {throw "Response does not contain data."}

        [PSCustomObject]@{
            Name       = $name
            Status     = "Valid"
            FreeTier   = $data.is_free_tier
            Used       = $quota.used
            Limit      = $quota.limit
            Remaining  = $quota.remaining
            DailyUSD   = $data.usage_daily
            WeeklyUSD  = $data.usage_weekly
            MonthlyUSD = $data.usage_monthly
            TotalUSD   = $data.usage
            BudgetUSD  = $data.limit_remaining
            Expires    = $data.expires_at
            Error      = $null
        }
    }
    catch {
        $message = $_.Exception.Message -replace 'sk-or-v1-[a-zA-Z0-9_-]+', '[REDACTED]'
        [PSCustomObject]@{
            Name       = $name
            Status     = "Failed"
            FreeTier   = $null
            Used       = $null
            Limit      = $null
            Remaining  = $null
            DailyUSD   = $null
            WeeklyUSD  = $null
            MonthlyUSD = $null
            TotalUSD   = $null
            BudgetUSD  = $null
            Expires    = $null
            Error      = "${stage}: $message"
        }
    }
}

# Daily request summary
Write-Host "`n========== DAILY REQUESTS ==========" -ForegroundColor Cyan
$results | Format-Table Name, Status, FreeTier, Used, Limit, Remaining -AutoSize

# Financial usage summary
Write-Host "`n========== FINANCIAL USAGE ==========" -ForegroundColor Cyan
$results | Format-Table Name, DailyUSD, WeeklyUSD, MonthlyUSD, TotalUSD, BudgetUSD -AutoSize

# Validation summary
Write-Host "`n========== SUMMARY ==========" -ForegroundColor Cyan
Write-Host "Total keys : $($keys.Count)"
Write-Host "Valid keys : $(@($results | Where-Object Status -eq 'Valid').Count)" -ForegroundColor Green
Write-Host "Failed keys: $(@($results | Where-Object Status -eq 'Failed').Count)"
Write-Host "Checked at : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

# Actual errors, if any
$failed = $results | Where-Object Status -eq "Failed"
if ($failed) {
    Write-Host "`n========== ERRORS ==========" -ForegroundColor Red

    $failed | Format-Table Name, Error -AutoSize -Wrap
}
