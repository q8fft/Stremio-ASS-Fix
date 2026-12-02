@echo off
setlocal
set "ASS_FIX_SELF=%~f0"
powershell.exe -NoLogo -NoProfile -Command "$s=[IO.File]::ReadAllText($env:ASS_FIX_SELF); $p=($s -split '(?m)^# POWERSHELL\r?$',2)[1]; & ([scriptblock]::Create($p))"
exit /b %errorlevel%
# POWERSHELL
$patch = @'
(async function(mode) {
 const cacheName = 'workbox-precache-v2-https://web.stremio.com/';
 const backupName = 'athbistudio-assfix-original-v1';
 const marker = 'ATHBISTUDIO CACHE PATCH ACTIVE';
 const ownMarker = 'ATHBISTUDIO ASS FIX V1';
 if (location.origin !== 'https://web.stremio.com') throw Error('Wrong Stremio origin');
 let c, k, original, js;
 for (let tries=0; tries<45; tries++) {
   if ((await caches.keys()).includes(cacheName)) {
     c = await caches.open(cacheName);
     const scripts = [...document.scripts].map(s => s.src).filter(Boolean);
     const keys = (await c.keys()).filter(x => {
       const u = new URL(x.url);
       return u.origin === location.origin && u.pathname.endsWith('/scripts/main.js');
     });
     const active = keys.filter(x => scripts.some(s => new URL(s).pathname === new URL(x.url).pathname));
     k = active.length === 1 ? active[0] : (active.length === 0 && keys.length === 1 ? keys[0] : null);
     if (k) { original = await c.match(k); if (original) break; }
   }
   await new Promise(r => setTimeout(r,1000));
 }
 if (!original) throw Error('Active main.js not found or ambiguous. Open Stremio home and retry.');
 js = await original.clone().text();
 const patched = s => s.includes(marker) || s.includes(ownMarker);
 const build = new URL(k.url).pathname.split('/')[1];
 if (mode === 'status') return {status: patched(js) ? 'PATCHED' : 'UNPATCHED', build};
 if (mode === 'restore') {
   if (!patched(js)) return {status:'ALREADY CLEAN',build};
   for (const name of [backupName,'athbistudio-backup']) {
     if (!(await caches.keys()).includes(name)) continue;
     const saved = await (await caches.open(name)).match(k);
     if (!saved || patched(await saved.clone().text())) continue;
     const body = await saved.clone().text();
     if (!body.includes('SUPPORTED_LOCAL_SUBTITLES') || !body.includes('MIME_SIGNATURES')) continue;
     await c.put(k,saved);
     if (await (await c.match(k)).text() !== body) throw Error('Restore verification failed');
     return {status:'RESTORED',build};
   }
   throw Error('No original backup for this exact build. Nothing changed.');
 }
 if (mode !== 'install') throw Error('Unknown mode');
 if (patched(js)) return {status:'ALREADY PATCHED (restore first to test clean install)',build};
 const patch = (from,to) => {
   if ([...js.matchAll(from)].length !== 1) throw Error('Unsupported build: '+from);
   js=js.replace(from,to);
 };
 patch(/"text\/vtt":\s*\["574542565454"\]/g,'$&,"text/x-ass":["5B53637269707420496E666F5D","EFBBBF5B53637269707420496E666F5D"]');
 patch(/SUPPORTED_LOCAL_SUBTITLES:\s*\["application\/x-subrip",\s*"text\/vtt"\]/g,'SUPPORTED_LOCAL_SUBTITLES:["application/x-subrip","text/vtt","text/x-ass"]');
 patch(/fonts:\s*\[([\w$]+\.fallbackFont)\]\.concat/g,'fonts:[$1,"https://cdn.jsdelivr.net/gh/notofonts/noto-fonts@main/hinted/ttf/NotoSansArabic/NotoSansArabic-Regular.ttf"].concat');
 const anchor='new Promise(function(I,A){var O;T={resolve:I,reject:A};try{if(O=new a.SubtitlesOctopus';
 if (js.split(anchor).length!==2) throw Error('Unsupported renderer version');
 js=js.replace(anchor,String.raw`new Promise(async function(I,A){var O;T={resolve:I,reject:A};try{
 let localFonts=[];
 try {
  const wanted=new Set([...n.matchAll(/^Style:\s*[^,\r\n]+,([^,\r\n]+)/gim),...n.matchAll(/\\fn([^\\}\r\n]+)/g)].map(m=>m[1].trim().replace(/^@/,"").toLowerCase()));
  const registry=globalThis.__assFonts ||= new Map();
  if(wanted.size && typeof window.queryLocalFonts==="function") for(const f of await window.queryLocalFonts()) {
   if(![f.family,f.fullName,f.postscriptName].some(x=>wanted.has(x.toLowerCase()))) continue;
   if(!registry.has(f.postscriptName)) registry.set(f.postscriptName,URL.createObjectURL(await f.blob()));
   localFonts.push(registry.get(f.postscriptName));
   console.log("ASS LOCAL FONT:",f.fullName);
  }
 }catch(err){console.warn("ASS LOCAL FONTS:",err)}
 if(l!==S){I(false);return;}
 if(O=new a.SubtitlesOctopus`);
 const from='r.fonts:e.fonts||[]),availableFonts:';
 if(js.split(from).length!==2) throw Error('Unsupported font configuration');
 js=js.replace(from,'r.fonts:e.fonts||[]).concat(localFonts),availableFonts:');
 js='console.log("'+ownMarker+'");\n'+js;
 // Check JavaScript syntax before touching the cache. Do not execute the bundle.
 new Function(js);
 const backup=await caches.open(backupName);
 if(!await backup.match(k)) await backup.put(k,original.clone());
 const saved=await backup.match(k);
 if(!saved || await saved.clone().text() !== await original.clone().text()) throw Error('Backup mismatch; nothing changed');
 const headers=new Headers(original.headers);
 for(const h of ['content-length','content-encoding','etag']) headers.delete(h);
 await c.put(k,new Response(js,{headers,status:original.status,statusText:original.statusText}));
 if(await (await c.match(k)).text() !== js) {
   await c.put(k,saved);
   throw Error('Write verification failed; restored original');
 }
 return {status:'INSTALLED',build};
})(__MODE__)
'@
$ErrorActionPreference = 'Stop'
$started = $null
$ws = $null
$exitCode = 0
function Close-Stremio($p) {
    if (!$p -or $p.HasExited) { return }
    [void]$p.CloseMainWindow()
    if (!$p.WaitForExit(4000)) { $p.Kill(); [void]$p.WaitForExit(5000) }
}
try {
    Write-Host 'AthbiStudio | Stremio ASS Fix 0.1 (Windows beta)' -ForegroundColor Cyan
    Write-Host '1. Install fix    2. Restore original    3. Check status    Q. Exit'
    $choice = Read-Host 'Choose'
    $mode = switch ($choice) { '1' {'install'} '2' {'restore'} '3' {'status'} default {''} }
    if (!$mode) { exit 0 }
    $running = @(Get-Process -Name 'stremio-shell-ng' -ErrorAction SilentlyContinue)
    $paths = @($running | ForEach-Object { $_.Path }) + @(
        "$env:LOCALAPPDATA\Programs\Stremio\stremio-shell-ng.exe",
        "$env:LOCALAPPDATA\Programs\StremioService\stremio-shell-ng.exe",
        "$env:ProgramFiles\Stremio\stremio-shell-ng.exe",
        "$env:LOCALAPPDATA\Stremio\stremio-shell-ng.exe"
    )
    $exe = $paths | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
    if (!$exe) {
        $exe = (Read-Host 'Enter full path to stremio-shell-ng.exe').Trim('"')
        if (!(Test-Path -LiteralPath $exe -PathType Leaf) -or [IO.Path]::GetFileName($exe) -ine 'stremio-shell-ng.exe') { throw 'Stremio 5 executable not found' }
    }
    Write-Host 'Stremio will close and reopen. Stop playback first. Disable DevTools Local overrides and Bypass for network.'
    if ((Read-Host 'Continue? [Y/N]') -notmatch '^(y|yes)$') { exit 0 }
    foreach($p in $running) { Close-Stremio $p }
    Start-Sleep -Seconds 2
    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
    $listener.Start(); $port = $listener.LocalEndpoint.Port; $listener.Stop()
    $old = [Environment]::GetEnvironmentVariable('WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS','Process')
    try {
        [Environment]::SetEnvironmentVariable('WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS',"--remote-debugging-port=$port --remote-debugging-address=127.0.0.1",'Process')
        $started = Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe) -PassThru
    } finally { [Environment]::SetEnvironmentVariable('WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS',$old,'Process') }
    Write-Host 'Waiting for Stremio...'
    $target = $null
    for($i=0; $i -lt 60 -and !$target; $i++) {
        try {
            $targets = Invoke-RestMethod -Uri "http://127.0.0.1:$port/json/list" -TimeoutSec 2 -ErrorAction Stop
            $target = $targets | Where-Object { $_.type -eq 'page' -and $_.url -match '^https://web\.stremio\.com(?:/|$)' -and $_.webSocketDebuggerUrl } | Select-Object -First 1
        } catch {}
        if(!$target) { Start-Sleep -Seconds 1 }
    }
    if(!$target) { throw 'Could not connect to Stremio WebView2. Check whether Stremio 5 opened.' }
    $uri = [Uri]$target.webSocketDebuggerUrl
    if($uri.Scheme -ne 'ws' -or !$uri.IsLoopback -or $uri.Port -ne $port) { throw 'Unexpected debugger address' }
    $ws = [Net.WebSockets.ClientWebSocket]::new()
    $cts = [Threading.CancellationTokenSource]::new(90000)
    $ws.ConnectAsync($uri,$cts.Token).GetAwaiter().GetResult()
    $expression = $patch.Replace('__MODE__',('"'+$mode+'"'))
    $msg = @{id=1;method='Runtime.evaluate';params=@{expression=$expression;awaitPromise=$true;returnByValue=$true;allowUnsafeEvalBlockedByCSP=$true}} | ConvertTo-Json -Depth 6 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($msg)
    $ws.SendAsync([ArraySegment[byte]]::new($bytes),[Net.WebSockets.WebSocketMessageType]::Text,$true,$cts.Token).GetAwaiter().GetResult()
    $buf = New-Object byte[] 16384
    do {
        $stream = [IO.MemoryStream]::new()
        do {
            $part = $ws.ReceiveAsync([ArraySegment[byte]]::new($buf),$cts.Token).GetAwaiter().GetResult()
            if($part.MessageType -eq [Net.WebSockets.WebSocketMessageType]::Close) { throw 'Debugger disconnected' }
            $stream.Write($buf,0,$part.Count)
        } until ($part.EndOfMessage)
        $reply = [Text.Encoding]::UTF8.GetString($stream.ToArray()) | ConvertFrom-Json
        $stream.Dispose()
    } until ($reply.id -eq 1)
    if($reply.error) { throw $reply.error.message }
    if($reply.result.exceptionDetails) { throw $reply.result.exceptionDetails.exception.description }
    $value = $reply.result.result.value
    if(!$value.status) { throw 'No confirmation from Stremio' }
    Write-Host ("{0} | Build: {1}" -f $value.status,$value.build) -ForegroundColor Green
} catch {
    Write-Host ('ERROR: '+$_.Exception.Message) -ForegroundColor Red
    $exitCode = 1
} finally {
    if($ws) { $ws.Dispose() }
    if($started) {
        try { Close-Stremio $started } catch { Write-Host 'Close Stremio fully before reopening it normally.' -ForegroundColor Yellow; $exitCode=1 }
        Start-Sleep -Seconds 2
        if($port) {
            try { $probe = Invoke-RestMethod -Uri "http://127.0.0.1:$port/json/version" -TimeoutSec 2 -ErrorAction Stop } catch { $probe=$null }
            if($probe) { Write-Host 'Debug port still open. Exit Stremio completely before restarting.' -ForegroundColor Yellow; $exitCode=1 }
            else { Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe) }
        }
    }
}
Write-Host 'Done. Press Enter to close.'
[void](Read-Host)
exit $exitCode
