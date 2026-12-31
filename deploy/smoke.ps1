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

    # Library
    $toad = '{"data":{"name":"Smoke Toad","tier":2,"kind":"Skulk","stat_difficulty":12,"major_threshold":6,"severe_threshold":11,"hp":4,"stress":2,"attack_modifier":1,"attack_name":"Tongue","attack_range":"Close","damage":"1d8+2","damage_type":"Physical"},"version":0}'
    $made = Request POST '/api/library/adversaries' $alice $toad
    Check 'a custom adversary can be created' ($made.Status -eq 201 -and $made.Text -like '*Smoke Toad*')
    $toadId = ($made.Text | ConvertFrom-Json).id
    Check 'and found by name, tier and type' ((Request GET '/api/library/adversaries?q=moke%20to&tier=2&category=Skulk' $alice).Text -like "*$toadId*")
    Check 'but not under another tier' ((Request GET '/api/library/adversaries?q=Smoke&tier=1' $alice).Text -notlike "*$toadId*")
    Check 'another guest cannot see it' ((Request GET '/api/library/adversaries?q=Smoke' $bob).Text -notlike "*$toadId*")
    Check 'or change it' ((Request PUT "/api/library/adversaries/$toadId" $bob ($toad -replace '"version":0', '"version":1')).Status -eq 404)
    Check 'or delete it' ((Request DELETE "/api/library/adversaries/$toadId" $bob).Status -eq 404)
    Check 'an invalid adversary is refused' ((Request POST '/api/library/adversaries' $alice ($toad -replace '"tier":2', '"tier":9')).Status -eq 422)
    Check 'a library write without the CSRF header is refused' ((Request DELETE "/api/library/adversaries/$toadId" $alice -NoCsrf).Status -eq 403)
    Check 'a stale library update is refused' ((Request PUT "/api/library/adversaries/$toadId" $alice ($toad -replace '"version":0', '"version":7')).Status -eq 409)

    $item = Request POST '/api/library/items' $alice '{"data":{"name":"Rope","kind":"Loot","description":"","rules_text":"","value":""},"version":0}'
    $itemId = ($item.Text | ConvertFrom-Json).id
    $npc = Request POST '/api/library/npcs' $alice "{`"data`":{`"name`":`"Ferry woman`",`"description`":`"`",`"motivation`":`"`",`"notes`":`"`",`"item_ids`":[`"$itemId`"]},`"version`":0}"
    Check 'an NPC can carry an item' ($npc.Status -eq 201 -and $npc.Text -like "*$itemId*")
    Check 'a deleted item leaves the NPC' ((Request DELETE "/api/library/items/$itemId" $alice).Status -eq 204 -and (Request GET '/api/library/npcs' $alice).Text -notlike "*$itemId*")
    Check 'the adversary can be deleted' ((Request DELETE "/api/library/adversaries/$toadId" $alice).Status -eq 204)
    # Party
    $hero = '{"data":{"name":"Smoke Ilsa","class_name":"Ranger","subclass":"","ancestry":"","community":"","level":2,"traits":{"agility":2,"strength":-1,"finesse":1,"instinct":1,"presence":0,"knowledge":0},"proficiency":2,"evasion":12,"hp":6,"stress":6,"hope":2,"armor":3,"major_threshold":7,"severe_threshold":14,"experiences":[{"name":"Sailor","bonus":2}],"class_features":"","domain_cards":"","weapons":[{"name":"Bow","attack_trait":"Agility","attack_range":"Far","damage":"d8+3","damage_type":"Physical","feature":""}],"inventory":"","gold":"","conditions":"","notes":""},"version":0}'
    $joined = Request POST '/api/heroes' $alice $hero
    Check 'a hero can be created' ($joined.Status -eq 201 -and $joined.Text -like '*Smoke Ilsa*')
    $heroId = ($joined.Text | ConvertFrom-Json).id
    $party = Request GET '/api/heroes' $alice
    Check 'and is in the party' ($party.Text -like "*$heroId*" -and ($party.Text | ConvertFrom-Json).items[0].data.weapons[0].damage -eq 'd8+3')
    Check 'another guest has a party of their own' ((Request GET '/api/heroes' $bob).Text -notlike "*$heroId*")
    $edit = $hero -replace '"version":0', '"version":1' -replace '"level":2', '"level":3'
    Check 'another guest cannot change the hero' ((Request PUT "/api/heroes/$heroId" $bob $edit).Status -eq 404)
    Check 'or delete it' ((Request DELETE "/api/heroes/$heroId" $bob).Status -eq 404)
    Check 'a hero can be edited' ((Request PUT "/api/heroes/$heroId" $alice $edit).Text -like '*"version": 2*')
    Check 'a stale hero update is refused' ((Request PUT "/api/heroes/$heroId" $alice $edit).Status -eq 409)
    Check 'an invalid hero is refused' ((Request POST '/api/heroes' $alice ($hero -replace '"level":2', '"level":11')).Status -eq 422)
    Check 'a hero write without the CSRF header is refused' ((Request DELETE "/api/heroes/$heroId" $alice -NoCsrf).Status -eq 403)
    Check 'a hero can be deleted' ((Request DELETE "/api/heroes/$heroId" $alice).Status -eq 204 -and (Request GET '/api/heroes' $alice).Text -notlike "*$heroId*")

    Check 'the about page data is served' ((Request GET '/api/about').Text -like '*srd_loaded*')
} finally {
    Remove-Item -Recurse -Force $dir
}
if ($failed) { throw "$failed check(s) failed" }
Write-Host 'All checks passed.'
