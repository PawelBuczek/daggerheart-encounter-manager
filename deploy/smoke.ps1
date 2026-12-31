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
    Check 'a new visitor has no encounters and no session' ($first.Text -eq '{"items":[],"bases":[]}' -and -not (Select-String -Quiet dem_session $alice -ErrorAction SilentlyContinue))
    Check 'a write without the CSRF header is refused' ((Request POST '/api/encounters' $alice '{"data":{"name":"x"},"version":0}' -NoCsrf).Status -eq 403)
    Check 'an empty name is refused' ((Request POST '/api/encounters' $alice '{"data":{"name":"  "},"version":0}').Status -eq 422)
    Check 'invalid JSON is refused' ((Request POST '/api/encounters' $alice 'nope').Status -eq 400)

    $note = "two Skulks, $([char]0x105)$([char]0x119) ''quoted''"
    $created = Request POST '/api/encounters' $alice "{`"data`":{`"name`":`"Ambush`",`"notes`":`"$note`"},`"version`":0}"
    Check 'the first save creates a guest' ($created.Status -eq 201 -and (Select-String -Quiet dem_session $alice))
    $id = ($created.Text | ConvertFrom-Json).items[0].id
    Check 'the saved record comes back' ((Request GET '/api/encounters' $alice).Text -like "*$id*Ambush*Skulks*")

    $update = '{"data":{"name":"Night ambush"},"version":1}'
    Check 'an update raises the version' ((Request PUT "/api/encounters/$id" $alice $update).Text -like '*"version":2*')
    Check 'a stale update is refused' ((Request PUT "/api/encounters/$id" $alice $update).Status -eq 409)
    Check 'a malformed id is not found' ((Request PUT '/api/encounters/nope' $alice $update).Status -eq 404)
    Check 'an update without a session is refused' ((Request PUT "/api/encounters/$id" '' $update).Status -eq 401)

    Check 'another guest can save' ((Request POST '/api/encounters' $bob '{"data":{"name":"Bridge"},"version":0}').Status -eq 201)
    Check 'and sees only their own' ((Request GET '/api/encounters' $bob).Text -notlike "*$id*")
    Check 'and cannot change yours' ((Request PUT "/api/encounters/$id" $bob '{"data":{"name":"mine"},"version":2}').Status -eq 404)
    Check 'or delete it' ((Request DELETE "/api/encounters/$id" $bob).Status -eq 404)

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

    # Builder: 4 heroes of tier 2 against 3 Skulks is 6 of 3*4+2+1 = 15 points.
    $foe = Request POST '/api/library/adversaries' $alice ($toad -replace 'Smoke Toad', 'Smoke Newt')
    $foeId = ($foe.Text | ConvertFrom-Json).id
    $coin = Request POST '/api/library/items' $alice '{"data":{"name":"Coin","kind":"Loot","description":"","rules_text":"","value":""},"version":0}'
    $coinId = ($coin.Text | ConvertFrom-Json).id
    function Plan([string]$Overrides, [int]$Version) {
        "{`"data`":{`"name`":`"Ford`",`"party_size`":4,`"party_tier`":2,`"adversaries`":[{`"base`":`"$foeId`",`"quantity`":3,`"overrides`":$Overrides,`"item_ids`":[`"$coinId`"]}],`"loot`":[{`"item_id`":`"$coinId`",`"quantity`":2}]},`"version`":$Version}"
    }
    $ford = Request POST '/api/encounters' $alice (Plan '{}' 0)
    $built = $ford.Text | ConvertFrom-Json
    $fordId = $built.items[0].id
    $budget = $built.items[0].budget
    Check 'an encounter is built with its budget' ($ford.Status -eq 201 -and $budget.spent -eq 6 -and $budget.budget -eq 15 -and $budget.challenge -eq 'Under')
    Check 'and comes with its base adversary' ($built.bases[0].id -eq $foeId)

    $solo = (Request PUT "/api/encounters/$fordId" $alice (Plan '{"kind":"Solo","hp":9}' 1)).Text | ConvertFrom-Json
    Check 'overrides change the budget' ($solo.items[0].budget.spent -eq 15 -and $solo.items[0].budget.budget -eq 12 -and $solo.items[0].budget.challenge -eq 'Over')
    Check 'and leave the base alone' ($solo.bases[0].data.kind -eq 'Skulk' -and $solo.bases[0].data.hp -eq 4)
    Check 'an invalid override is refused' ((Request PUT "/api/encounters/$fordId" $alice (Plan '{"hp":0}' 2)).Status -eq 422)
    Check 'another guest cannot use your adversary' ((Request POST '/api/encounters' $bob (Plan '{}' 0)).Status -eq 422)

    # Live run: 3 Newts and no heroes.
    $run = Request POST '/api/runs' $alice "{`"encounter_id`":`"$fordId`"}"
    $started = $run.Text | ConvertFrom-Json
    $runId = $started.id
    Check 'a run is started with numbered adversaries' ($run.Status -eq 201 -and $started.data.combatants.Count -eq 3 -and $started.data.combatants[2].name -eq 'Smoke Newt 3')
    Check 'another guest cannot start yours' ((Request POST '/api/runs' $bob "{`"encounter_id`":`"$fordId`"}").Status -eq 404)
    $started.data.fear = 3
    $started.data.combatants[0].hp_marked = 2
    $change = @{ data = $started.data; version = 1 } | ConvertTo-Json -Depth 10 -Compress
    Check 'a change is saved' ((Request PUT "/api/runs/$runId" $alice $change).Status -eq 200)
    Check 'and resumed' (((Request GET '/api/runs' $alice).Text | ConvertFrom-Json).items[0].data.combatants[0].hp_marked -eq 2)
    Check 'a stale change is refused' ((Request PUT "/api/runs/$runId" $alice $change).Status -eq 409)
    Check 'another guest cannot see or change the run' ((Request GET '/api/runs' $bob).Text -notlike "*$runId*" -and (Request PUT "/api/runs/$runId" $bob $change).Status -eq 404)

    Check 'an adversary in use can be deleted' ((Request DELETE "/api/library/adversaries/$foeId" $alice).Status -eq 204)
    Check 'it leaves the library' ((Request GET '/api/library/adversaries?q=Newt' $alice).Text -notlike "*$foeId*")
    Check 'and cannot be deleted twice' ((Request DELETE "/api/library/adversaries/$foeId" $alice).Status -eq 404)
    $kept = (Request GET '/api/encounters' $alice).Text | ConvertFrom-Json
    Check 'but stays in the encounter' (($kept.bases | Where-Object id -eq $foeId).deleted -eq $true)

    Check 'a deleted item leaves the loot' ((Request DELETE "/api/library/items/$coinId" $alice).Status -eq 204 -and (Request GET '/api/encounters' $alice).Text -notlike "*$coinId*")
    Check 'an encounter can be deleted' ((Request DELETE "/api/encounters/$fordId" $alice).Status -eq 204 -and (Request GET '/api/encounters' $alice).Text -notlike "*$fordId*")

    Check 'the run outlives its encounter' ((Request GET '/api/runs' $alice).Text -like "*$runId*")
    Check 'a run can be deleted' ((Request DELETE "/api/runs/$runId" $alice).Status -eq 204)

    Check 'the about page data is served' ((Request GET '/api/about').Text -like '*srd_loaded*')
} finally {
    Remove-Item -Recurse -Force $dir
}
if ($failed) { throw "$failed check(s) failed" }
Write-Host 'All checks passed.'
