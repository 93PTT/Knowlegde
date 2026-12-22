$ErrorActionPreference = 'Stop'
$root = [System.IO.Path]::GetFullPath($PSScriptRoot)
$rootPrefix = $root.TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 8000)
try {
  $listener.Start()
} catch {
  Write-Host "Khong mo duoc cong 8000: $($_.Exception.Message)"
  Write-Host 'Neu Knowledge server dang chay, hay dong cua so PowerShell server cu truoc.'
  Read-Host 'Nhan Enter de dong'
  exit 1
}
Write-Host 'Knowledge dang chay tai http://localhost:8000/'
Write-Host 'Giu cua so nay mo. Dong cua so de dung server.'
$mime = @{
  '.html' = 'text/html; charset=utf-8'; '.css' = 'text/css; charset=utf-8'
  '.js' = 'text/javascript; charset=utf-8'; '.svg' = 'image/svg+xml'
  '.png' = 'image/png'; '.jpg' = 'image/jpeg'; '.jpeg' = 'image/jpeg'
}
try {
  while ($listener.Server.IsBound) {
    $client = $listener.AcceptTcpClient()
    try {
      $stream = $client.GetStream()
      $reader = [System.IO.StreamReader]::new($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
      $requestLine = $reader.ReadLine()
      if ([string]::IsNullOrWhiteSpace($requestLine)) { $client.Close(); continue }
      while ($true) { $line = $reader.ReadLine(); if ($null -eq $line -or $line -eq '') { break } }
      $parts = $requestLine.Split(' ')
      $method = $parts[0]
      $path = [System.Uri]::UnescapeDataString(([string]$parts[1]).Split('?')[0])
      if ($path -eq '/') { $path = '/index.html' }
      $relative = $path.TrimStart('/').Replace('/', [System.IO.Path]::DirectorySeparatorChar)
      $file = [System.IO.Path]::GetFullPath((Join-Path $root $relative))
      if (($file -ne $root) -and (-not $file.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase))) {
        $status = '403 Forbidden'; $body = [System.Text.Encoding]::UTF8.GetBytes('Forbidden'); $type = 'text/plain; charset=utf-8'
      } elseif (($method -ne 'GET') -and ($method -ne 'HEAD')) {
        $status = '405 Method Not Allowed'; $body = [byte[]]@(); $type = 'text/plain; charset=utf-8'
      } elseif (-not [System.IO.File]::Exists($file)) {
        $status = '404 Not Found'; $body = [System.Text.Encoding]::UTF8.GetBytes('Not found'); $type = 'text/plain; charset=utf-8'
      } else {
        $status = '200 OK'; $body = [System.IO.File]::ReadAllBytes($file); $ext = [System.IO.Path]::GetExtension($file).ToLowerInvariant(); $type = $mime[$ext]
        if (-not $type) { $type = 'application/octet-stream' }
      }
      $headers = "HTTP/1.1 $status`r`nContent-Type: $type`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
      $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($headers)
      $stream.Write($headerBytes, 0, $headerBytes.Length)
      if ($method -ne 'HEAD' -and $body.Length -gt 0) { $stream.Write($body, 0, $body.Length) }
      $stream.Flush()
    } catch {
      Write-Host "Request error: $($_.Exception.Message)"
    } finally {
      $client.Close()
    }
  }
} finally {
  $listener.Stop()
}
