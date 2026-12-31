# End-to-end checks of a deployed stack. Creates two throwaway guests.
param([string]$Base = 'http://localhost:8080')
$ErrorActionPreference = 'Stop'
$failed = 0
$dir = Join-Path ([IO.Path]::GetTempPath()) "dem-smoke-$PID"
New-Item -ItemType Directory -Force $dir | Out-Null
$alice = Join-Path $dir 'alice'
$bob = Join-Path $dir 'bob'
$body = Join-Path $dir 'body.json'
$reply = Join-Path $dir 'reply'

function Request([string]$Method, [string]$Path, [string]$Jar, [string]$Json, [switch]$NoCsrf) {
    $arguments = @('-s', '-o', $reply, '-w', '%{http_code}', '-X', $Method, "$Base$Path")
    if ($Jar) { $arguments += @('-b', $Jar, '-c', $Jar) }
    if (-not $NoCsrf) { $arguments += @('-H', 'x-requested-with: encounter-manager') }
    if ($Json) {
        [IO.File]::WriteAllText($body, $Json)
        $arguments += @('-H', 'content-type: application/json', '--data-binary', "@$body")
    }
    $status = & curl.exe @arguments
    $text = if (Test-Path $reply) { [IO.File]::ReadAllText($reply) } else { '' }
    Remove-Item $reply -ErrorAction SilentlyContinue
    [pscustomobject]@{ Status = [int]$status; Text = $text }
}

function Check([string]$Name, [bool]$Ok) {
    if ($Ok) { Write-Host "pass  $Name" } else { Write-Host "FAIL  $Name"; $script:failed++ }
}

try {
    Check 'the page is served' ((Request GET '/').Text -like '*<title>Encounter manager</title>*')
    foreach ($asset in 'bridge.js', 'host.js', 'window.js', 'render.js', 'editor.js', 'abi.js', 'trap.js', 'ui.wgsl') {
        Check "$asset is served" ((Request GET "/$asset").Status -eq 200)
    }
    $wasm = & curl.exe -s -o NUL -w '%{content_type}' "$Base/surface.wasm"
    Check 'wasm has its content type' ($wasm -eq 'application/wasm')
    Check 'API is ready' ((Request GET '/api/readyz').Status -eq 200)

    $first = Request GET '/api/encounters' $alice
    Check 'a new visitor has no encounters and no session' ($first.Text -eq '{"items":[]}' -and -not (Select-String -Quiet dem_session $alice -ErrorAction SilentlyContinue))
    Check 'a write without the CSRF header is refused' ((Request POST '/api/encounters' $alice '{"name":"x","notes":""}' -NoCsrf).Status -eq 403)
    Check 'an empty name is refused' ((Request POST '/api/encounters' $alice '{"name":"  ","notes":""}').Status -eq 422)
    Check 'invalid JSON is refused' ((Request POST '/api/encounters' $alice 'nope').Status -eq 400)

    $note = "two Skulks, $([char]0x105)$([char]0x119) ''quoted''"
    $created = Request POST '/api/encounters' $alice "{`"name`":`"Ambush`",`"notes`":`"$note`"}"
    Check 'the first save creates a guest' ($created.Status -eq 201 -and (Select-String -Quiet dem_session $alice))
    $id = ($created.Text | ConvertFrom-Json).id
    Check 'the saved record comes back' ((Request GET '/api/encounters' $alice).Text -like "*$id*Ambush*Skulks*")

    $update = '{"name":"Night ambush","notes":"","version":1}'
    Check 'an update raises the version' ((Request PUT "/api/encounters/$id" $alice $update).Text -like '*"version":2*')
    Check 'a stale update is refused' ((Request PUT "/api/encounters/$id" $alice $update).Status -eq 409)
    Check 'a malformed id is not found' ((Request PUT '/api/encounters/nope' $alice $update).Status -eq 404)
    Check 'an update without a session is refused' ((Request PUT "/api/encounters/$id" '' $update).Status -eq 401)

    Check 'another guest can save' ((Request POST '/api/encounters' $bob '{"name":"Bridge","notes":""}').Status -eq 201)
    Check 'and sees only their own' ((Request GET '/api/encounters' $bob).Text -notlike "*$id*")
    Check 'and cannot change yours' ((Request PUT "/api/encounters/$id" $bob '{"name":"mine","notes":"","version":2}').Status -eq 404)
} finally {
    Remove-Item -Recurse -Force $dir
}
if ($failed) { throw "$failed check(s) failed" }
Write-Host 'All checks passed.'
