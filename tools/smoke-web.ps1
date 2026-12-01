param(
    [ValidateRange(1024,65535)][int]$Port = 8061,
    [string]$ChromePath = 'C:\Program Files\Google\Chrome\Application\chrome.exe',
    [switch]$Software
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $PSScriptRoot
$webPort = $Port
New-Item -ItemType Directory -Path (Join-Path $here '.godot') -Force | Out-Null
$chrome = (Resolve-Path -LiteralPath $ChromePath).Path
$profile = Join-Path $here ('.godot/chrome-' + [Guid]::NewGuid())
$server = $null
$browser = $null
$socket = $null
$timeout = [Threading.CancellationTokenSource]::new([TimeSpan]::FromMinutes(2))
$script:commandId = 0
function Send-Command($method,$arguments) {
    $script:commandId++
    $request = @{ id=$script:commandId; method=$method; params=$arguments } | ConvertTo-Json -Compress -Depth 12
    $bytes = [Text.Encoding]::UTF8.GetBytes($request)
    $socket.SendAsync([ArraySegment[byte]]::new($bytes),[Net.WebSockets.WebSocketMessageType]::Text,$true,$timeout.Token).GetAwaiter().GetResult() | Out-Null
    $buffer = New-Object byte[] 32768
    while ($true) {
        $memory = [IO.MemoryStream]::new()
        try {
            do {
                $part = $socket.ReceiveAsync([ArraySegment[byte]]::new($buffer),$timeout.Token).GetAwaiter().GetResult()
                if ($part.MessageType -eq [Net.WebSockets.WebSocketMessageType]::Close) { throw 'Browser closed its test socket' }
                $memory.Write($buffer,0,$part.Count)
            } until ($part.EndOfMessage)
            $message = [Text.Encoding]::UTF8.GetString($memory.ToArray()) | ConvertFrom-Json
        } finally { $memory.Dispose() }
        if ($message.method -eq 'Runtime.exceptionThrown') { throw ($message.params.exceptionDetails | ConvertTo-Json -Depth 10) }
        if ($message.id -eq $script:commandId) {
            if ($message.error) { throw ($message.error | ConvertTo-Json -Depth 10) }
            return $message.result
        }
    }
}
function Read-Page($expression) {
    return (Send-Command 'Runtime.evaluate' @{expression=$expression; returnByValue=$true}).result.value
}
function Press-Key($type,$code,$key,$number) {
    Send-Command 'Input.dispatchKeyEvent' @{type=$type;code=$code;key=$key;windowsVirtualKeyCode=$number;nativeVirtualKeyCode=$number} | Out-Null
}
function Screenshot($name) {
    $content = (Send-Command 'Page.captureScreenshot' @{format='png'}).data
    [IO.File]::WriteAllBytes((Join-Path $here "build/$name.png"),[Convert]::FromBase64String($content))
}
try {
    $server = Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$here\tools\serve-web.ps1`"","-Port",$webPort) -WindowStyle Hidden -PassThru
    $rendererFlags = if ($Software) { @('--use-angle=swiftshader','--enable-unsafe-swiftshader') } else { @('--enable-gpu','--use-angle=d3d11') }
    $browserArgs = @('--headless=new','--disable-background-networking','--no-first-run','--remote-debugging-port=0',"--user-data-dir=`"$profile`"",'--window-size=1152,648','about:blank') + $rendererFlags
    $browser = Start-Process $chrome -ArgumentList $browserArgs -WindowStyle Hidden -PassThru
    $page = $null
    for($i=0; $i -lt 25 -and -not $page; $i++) {
        try {
            $portFile = Join-Path $profile 'DevToolsActivePort'
            $debugPort = Get-Content -LiteralPath $portFile -TotalCount 1
            $items = (curl.exe --noproxy '*' -fsS "http://127.0.0.1:$debugPort/json/list" | Out-String) | ConvertFrom-Json
            $page = $items | Where-Object { $_.type -eq 'page' } | Select-Object -First 1
        }
        catch { Start-Sleep -Milliseconds 350 }
    }
    if (-not $page) { throw 'Browser debugger did not start' }
    $socket = [Net.WebSockets.ClientWebSocket]::new()
    $socket.ConnectAsync([Uri]$page.webSocketDebuggerUrl,$timeout.Token).GetAwaiter().GetResult() | Out-Null
    Send-Command 'Runtime.enable' @{} | Out-Null
    Send-Command 'Page.navigate' @{url="http://localhost:$webPort/"} | Out-Null
    $ready = $false
    for($i=0; $i -lt 80 -and -not $ready; $i++) {
        $ready = Read-Page "document.readyState === 'complete' && document.getElementById('canvas')?.width > 600 && !document.getElementById('status')"
        if (-not $ready) { Start-Sleep -Milliseconds 450 }
    }
    if (-not $ready) { throw ('Game did not reach its menu: ' + (Read-Page "document.body?.innerText")) }
    $renderer = Read-Page "(() => { const gl = document.querySelector('canvas').getContext('webgl2'); const ext = gl?.getExtension('WEBGL_debug_renderer_info'); return ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : 'unavailable'; })()"
    "WebGL renderer: $renderer"
    Start-Sleep -Milliseconds 750
    Screenshot 'web-menu'
    Press-Key 'keyDown' 'Enter' 'Enter' 13
    Press-Key 'keyUp' 'Enter' 'Enter' 13
    Start-Sleep -Milliseconds 600
    Press-Key 'keyDown' 'KeyW' 'w' 87
    Press-Key 'keyDown' 'ShiftLeft' 'Shift' 16
    Start-Sleep -Milliseconds 850
    Press-Key 'keyUp' 'ShiftLeft' 'Shift' 16
    Start-Sleep -Milliseconds 3150
    Press-Key 'keyUp' 'KeyW' 'w' 87
    Screenshot 'web-drive'
    Press-Key 'keyDown' 'Escape' 'Escape' 27
    Press-Key 'keyUp' 'Escape' 'Escape' 27
    Start-Sleep -Milliseconds 450
    Screenshot 'web-pause'
    'Web game initialized. Captured menu, driving, and pause states.'
    $cached = $false
    for($i=0; $i -lt 20 -and -not $cached; $i++) {
        $readyCheck = Send-Command 'Runtime.evaluate' @{
            expression="(async () => Boolean(navigator.serviceWorker?.controller) && (await caches.keys()).length > 0)()"
            returnByValue=$true
            awaitPromise=$true
            replMode=$true
        }
        $cached = $readyCheck.result.value
        if (-not $cached) { Start-Sleep -Milliseconds 450 }
    }
    if ($cached) {
        Stop-Process -Id $server.Id
        $server.WaitForExit()
        Send-Command 'Page.reload' @{} | Out-Null
        Start-Sleep -Seconds 2
        $ready = $false
        for($i=0; $i -lt 25 -and -not $ready; $i++) {
            $ready = Read-Page "document.readyState === 'complete' && document.getElementById('canvas')?.width > 600 && !document.getElementById('status')"
            if (-not $ready) { Start-Sleep -Milliseconds 450 }
        }
        if (-not $ready) { throw 'Web game did not load after the local server stopped' }
        'Offline reload passed after the first Web load.'
    } else {
        throw 'Web service worker did not take control on time'
    }
} finally {
    if ($socket){ $socket.Dispose() }
    if ($browser -and -not $browser.HasExited){ Stop-Process -Id $browser.Id }
    if ($server -and -not $server.HasExited){ Stop-Process -Id $server.Id }
    $timeout.Dispose()
}



