param([ValidateRange(1024,65535)][int]$Port = 8060)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$web = (Resolve-Path -LiteralPath (Join-Path $project 'build/web')).Path
if (-not (Test-Path -LiteralPath (Join-Path $web 'index.html'))) { throw 'Export the Web build before serving it.' }
$mime = @{
    '.html' = 'text/html; charset=utf-8'
    '.js' = 'text/javascript; charset=utf-8'
    '.wasm' = 'application/wasm'
    '.json' = 'application/json'
    '.png' = 'image/png'
}
$listener = [Net.HttpListener]::new()
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()
Write-Host "Serving $web at http://localhost:$Port/"
try {
    while ($listener.IsListening) {
        $request = $listener.GetContext()
        try {
            $relative = [Uri]::UnescapeDataString($request.Request.Url.AbsolutePath).TrimStart('/')
            if (-not $relative) { $relative = 'index.html' }
            $target = [IO.Path]::GetFullPath((Join-Path $web $relative))
            if (-not $target.StartsWith($web + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -or -not [IO.File]::Exists($target)) {
                $request.Response.StatusCode = 404
                continue
            }
            $type = $mime[[IO.Path]::GetExtension($target)]
            $request.Response.ContentType = if ($type) { $type } else { 'application/octet-stream' }
            $file = [IO.File]::OpenRead($target)
            try {
                $request.Response.ContentLength64 = $file.Length
                $file.CopyTo($request.Response.OutputStream)
            } finally {
                $file.Dispose()
            }
        } catch [Net.HttpListenerException] {
            # The browser can cancel a request during reload.
        } finally {
            $request.Response.Close()
        }
    }
} finally {
    $listener.Stop()
    $listener.Close()
}
