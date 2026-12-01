param(
    [ValidateSet('Run','Editor','Test','DriveTest','CampaignTest','Export')][string]$Action = 'Run',
    [ValidateSet('Windows','Linux','Web','Android','macOS')][string]$Platform = 'Windows'
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$workspace = Split-Path -Parent $project
$common = Join-Path $workspace 'common'
$install = Join-Path $common 'godot/4.7.2'
$engine = Join-Path $install 'Godot_v4.7.2-stable_win64_console.exe'
if (-not (Test-Path -LiteralPath $engine)) { throw "Install the standard Godot 4.7.2 Windows editor in $install. See README.md." }
$argsList = @('--path', $project)
switch ($Action) {
    'Run' {}
    'Editor' { $argsList += '--editor' }
    'Test' { $argsList += @('--headless','--quit-after','600','--script','res://tests/rules_test.gd') }
    'DriveTest' { $argsList += @('--headless','--fixed-fps','60','--quit-after','33000','--script','res://tests/drive_test.gd') }
    'CampaignTest' { $argsList += @('--headless','--fixed-fps','60','--quit-after','360000','--script','res://tests/drive_test.gd','--','3','33') }
    'Export' {
        $outputs = @{ Windows='SwitchbackSignal.exe'; Linux='SwitchbackSignal.x86_64'; Web='index.html'; Android='SwitchbackSignal.apk'; macOS='SwitchbackSignal.zip' }
        $folder = Join-Path $project ('build/' + $Platform.ToLowerInvariant())
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
        New-Item -ItemType File -Path (Join-Path $project 'build/.gdignore') -Force | Out-Null
        $argsList += @('--headless','--export-debug',$Platform,(Join-Path $folder $outputs[$Platform]))
    }
}
& $engine @argsList
$exportCode = $LASTEXITCODE
if ($exportCode -eq 0 -and $Action -eq 'Export' -and $Platform -eq 'Web') {
    # Precache the executable payload during service worker installation.
    $workerPath = Join-Path $folder 'index.service.worker.js'
    $worker = [IO.File]::ReadAllText($workerPath)
    $cacheInstall = 'cache.addAll(CACHED_FILES)'
    $cacheLookup = 'let cached = await cache.match(event.request);'
    if (-not $worker.Contains($cacheInstall) -or -not $worker.Contains($cacheLookup)) {
        throw 'The Godot Web service worker layout changed. Review the offline cache rules.'
    }
    $worker = $worker.Replace($cacheInstall, 'cache.addAll(FULL_CACHE)')
    $worker = $worker.Replace($cacheLookup, @'
let cached = await cache.match(event.request);
				if (!cached && isNavigate && new URL(event.request.url).pathname === new URL(self.registration.scope).pathname) {
					cached = await cache.match(CACHED_FILES[0]);
				}
'@)
    [IO.File]::WriteAllText($workerPath, $worker, [Text.UTF8Encoding]::new($false))
}
exit $exportCode

