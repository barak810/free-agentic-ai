##############
# OpenRouter #
##############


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

#---------------------------------------#
#------------ Fetch a reply ------------#

$Key = $keys["barak814"]
$body = @{
  model = "nvidia/nemotron-3.5-super-vl:free"
  messages = @(@{ role = "user"; content = "How many r's are in the word 'strawberry?'" })
} | ConvertTo-Json -Depth 5
Invoke-RestMethod -Uri "https://openrouter.ai/api/v1/chat/completions" `
  -Method Post -ContentType "application/json" -Body $body `
  -Headers @{ Authorization = "Bearer $key" }
Invoke-RestMethod https://openrouter.ai/api/v1/key -Headers @{Authorization="Bearer $key"} | ConvertTo-Json -Depth 5

#---------------------------------------#
#------ Verify Quota for all keys ------#

$uri = "https://openrouter.ai/api/v1/key"
$quotaResults = foreach ($name in $keys.Keys) {
    try {
        $headers = @{ Authorization = "Bearer $($keys[$name])" }
        $data = (Invoke-RestMethod -Uri $uri -Headers $headers -ErrorAction Stop).data
        $quota = $data.free_model_daily_requests

        [PSCustomObject]@{
            Name      = $name
            Status    = "Valid"
            Used      = $quota.used
            Limit     = $quota.limit
            Remaining = $quota.remaining
            UsageUSD  = $data.usage
            BudgetUSD = $data.limit_remaining
            Error     = $null
        }
    }
    catch {
        [PSCustomObject]@{
            Name      = $name
            Status    = "Failed"
            Used      = $null
            Limit     = $null
            Remaining = $null
            UsageUSD  = $null
            BudgetUSD = $null
            Error     = $_.Exception.Message -replace 'sk-or-v1-[a-zA-Z0-9_-]+', '[REDACTED]'
        }
    }
}

$quotaResults | Format-Table -AutoSize -Wrap


#---------------------------------------#
#------------- List Models -------------#

# Configuration
$apiKey = $keys["qognify"]
$testModels = $true
$baseUri = "https://openrouter.ai/api/v1"
$headers = @{Authorization = "Bearer $apiKey"}

# Retrieve free text-chat models
$models = (Invoke-RestMethod -Uri "$baseUri/models" -Headers $headers -ErrorAction Stop).data |
    Where-Object {$_.id -like "*:free" -and $_.architecture.input_modalities -contains "text" -and
        $_.architecture.output_modalities -contains "text" } | Sort-Object created -Descending

Write-Host "Found $($models.Count) free models" -ForegroundColor Cyan


# Fetch models from the past 90 days
$cutoff = [DateTimeOffset]::UtcNow.AddDays(-90).ToUnixTimeSeconds()

$models = $models | Where-Object {
    $_.created -ge $cutoff
}


$stopTesting = $false
$i = 0

$results = foreach ($model in $models) {

    $i++
    $status = "Listed / Not tested"

    if ($testModels -and -not $stopTesting) {

        Write-Host "[$i/$($models.Count)] Testing $($model.id)" `
            -ForegroundColor Cyan

        $body = @{
            model = $model.id
            messages = @(
                @{
                    role    = "user"
                    content = "Reply with exactly the word OK."
                }
            )
            max_tokens = 256
            stream     = $false
        } | ConvertTo-Json -Depth 10

        try {
            $response = Invoke-RestMethod `
                -Uri "$baseUri/chat/completions" `
                -Method Post `
                -Headers $headers `
                -ContentType "application/json" `
                -Body $body `
                -TimeoutSec 60 `
                -ErrorAction Stop

            $choice = $response.choices |
                Select-Object -First 1

            if ($response.error -or
                $choice.finish_reason -eq "error") {

                $status = "No - API error"

            } elseif (-not [string]::IsNullOrWhiteSpace(
                $choice.message.content)) {

                $status = "Yes - Working"

            } else {

                $status = "HTTP 200 - No text"
            }
        }
        catch {
            $code = $null
            $source = $null

            if ($_.Exception.Response) {
                $code = [int]$_.Exception.Response.StatusCode
            }
			try {
				if ($_.ErrorDetails.Message) {
					$err = $_.ErrorDetails.Message |
						ConvertFrom-Json -ErrorAction Stop

					$source = $err.error.metadata.limit_source
				}
			} catch {}

            $status = switch ($code) {
                400 { "HTTP 400 - Bad request" }
                401 { "HTTP 401 - Invalid key" }
                402 { "HTTP 402 - Credit limit" }
                403 { "HTTP 403 - Forbidden" }
                404 { "HTTP 404 - No endpoint" }
                429 { "HTTP 429 - Rate limited" }
                500 { "HTTP 500 - Server error" }
                502 { "HTTP 502 - Provider error" }
                503 { "HTTP 503 - Unavailable" }
                default {
                    if ($code) { "HTTP $code" }
                    else { "Connection error / Timeout" }
                }
            }

            # Stop on authentication, account or quota errors.
            # Upstream model-specific throttling is recorded
            # without retrying that model.
            if ($code -in @(401, 402, 403) -or
                ($code -eq 429 -and
                 $source -ne "upstream_provider_shared_pool")) {

                $stopTesting = $true
                Write-Warning "Further inference tests stopped."
            }
        }

        # Avoid excessive request frequency
        Start-Sleep -Seconds 4

    } elseif ($stopTesting) {

        $status = "Not tested - Limit reached"
    }

    $added = if ($model.created) {
        [DateTimeOffset]::FromUnixTimeSeconds(
            [long]$model.created
        ).UtcDateTime.ToString("yyyy-MM-dd")
    } else {
        "Unknown"
    }

    [PSCustomObject]@{
        Model               = $model.id
        Added               = $added
        "Context tokens"    = $model.context_length
        "Max output tokens" = $model.top_provider.max_completion_tokens
        Input               = $model.architecture.input_modalities -join ", "
        "Available/Working" = $status
    }
}

# Display results
Write-Host "`n========== FREE OPENROUTER MODELS ==========" `
    -ForegroundColor Cyan

$results | Format-Table -AutoSize -Wrap

# Display summary
Write-Host "`n========== SUMMARY ==========" `
    -ForegroundColor Cyan

Write-Host "Total models : $($results.Count)"
Write-Host "Working      : $(@($results | Where-Object { $_.'Available/Working' -eq 'Yes - Working' }).Count)"
Write-Host "Checked at   : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"



# Optional CSV export
# $results | Export-Csv "C:\temp\openrouter_models.csv" `
#     -NoTypeInformation -Encoding UTF8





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
