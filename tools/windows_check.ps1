# Confere o executável do Windows exportado: abre o jogo com a autoverificação
# (--verificar), que passa por todos os lugares e lê todos os dados, e falha se ela não
# disser "OK". No modo "window", antes disso abre o jogo normal por alguns segundos e
# guarda uma foto da tela com o menu principal.
#
# Uso: tools/windows_check.ps1 -Zip <Fragmentos-windows.zip> -Mode headless|window [-Shot foto.png]
param(
    [Parameter(Mandatory = $true)][string]$Zip,
    [Parameter(Mandatory = $true)][ValidateSet("headless", "window")][string]$Mode,
    [string]$Shot = ""
)
$ErrorActionPreference = "Stop"

$dir = Join-Path $env:RUNNER_TEMP "jogo_$Mode"
if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
Expand-Archive -Force -Path $Zip -DestinationPath $dir
$exe = Join-Path $dir "Fragmentos.exe"
$gameLog = Join-Path $env:APPDATA "Godot\app_userdata\Fragmentos\logs\fragmentos.log"

function Start-Game([string[]]$GameArgs, [string]$Name) {
    $out = Join-Path $dir "$Name.saida.txt"
    $err = Join-Path $dir "$Name.erros.txt"
    $options = @{ FilePath = $exe; PassThru = $true; RedirectStandardOutput = $out; RedirectStandardError = $err }
    if ($GameArgs.Count -gt 0) { $options.ArgumentList = $GameArgs }
    return Start-Process @options
}

function Show-Output([string]$Name) {
    foreach ($file in @("$Name.saida.txt", "$Name.erros.txt")) {
        $path = Join-Path $dir $file
        if (Test-Path $path) { Get-Content $path }
    }
    if (Test-Path $gameLog) { Write-Output "--- log do jogo"; Get-Content $gameLog }
}

if ($Mode -eq "window" -and $Shot -ne "") {
    $menu = Start-Game @() "menu"
    Start-Sleep -Seconds 10
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bitmap = New-Object System.Drawing.Bitmap $bounds.Width, $bounds.Height
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.CopyFromScreen($bounds.Location, [System.Drawing.Point]::Empty, $bounds.Size)
    $bitmap.Save($Shot, [System.Drawing.Imaging.ImageFormat]::Png)
    # Miniatura em texto no log, para conferir a foto sem baixar o pacote.
    $thumb = New-Object System.Drawing.Bitmap 640, ([int](640 * $bounds.Height / $bounds.Width))
    $thumbGraphics = [System.Drawing.Graphics]::FromImage($thumb)
    $thumbGraphics.DrawImage($bitmap, 0, 0, $thumb.Width, $thumb.Height)
    $thumbFile = [System.IO.Path]::ChangeExtension($Shot, ".mini.jpg")
    $thumb.Save($thumbFile, [System.Drawing.Imaging.ImageFormat]::Jpeg)
    Write-Output ("MINIATURA windows_menu.mini.jpg " + [Convert]::ToBase64String([IO.File]::ReadAllBytes($thumbFile)))
    $thumbGraphics.Dispose(); $thumb.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
    if ($menu.HasExited) { Show-Output "menu"; throw "O jogo fechou antes da foto (código $($menu.ExitCode))." }
    Stop-Process -Id $menu.Id -Force
    Start-Sleep -Seconds 2
    $menuLog = if (Test-Path $gameLog) { Get-Content -Raw $gameLog } else { "" }
    if ($menuLog -notmatch "Menu principal carregado") { Show-Output "menu"; throw "O menu principal não abriu com janela." }
    Write-Output "Menu principal aberto com janela; foto em $Shot."
}

$gameArgs = @("--verificar")
if ($Mode -eq "headless") { $gameArgs = @("--headless") + $gameArgs }
$check = Start-Game $gameArgs "verificar"
if (-not $check.WaitForExit(300000)) {
    Stop-Process -Id $check.Id -Force
    Show-Output "verificar"
    throw "A autoverificação passou de 5 minutos."
}
$code = $check.ExitCode
Show-Output "verificar"
$text = (Get-Content -Raw (Join-Path $dir "verificar.saida.txt") -ErrorAction SilentlyContinue) + `
    (Get-Content -Raw $gameLog -ErrorAction SilentlyContinue)
if ($code -ne 0 -or $text -notmatch "Tudo certo|VERIFICAÇÃO: OK") {
    throw "A autoverificação falhou no Windows (modo $Mode, código $code)."
}
if ($text -match "SCRIPT ERROR|Parse Error|leaked at exit|still in use at exit") {
    throw "Erro de script ou vazamento no Windows (modo $Mode)."
}
Write-Output "Executável do Windows ($Mode): autoverificação OK."
