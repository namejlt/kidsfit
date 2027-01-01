# Draw KidsFit's original app icon with System.Drawing and write the three
# launcher/start-window PNGs used by the Harmony project. No external artwork.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$appIcon = Join-Path $root 'AppScope\resources\base\media\app_icon.png'
$entryIcon = Join-Path $root 'entry\src\main\resources\base\media\icon.png'
$startIcon = Join-Path $root 'entry\src\main\resources\base\media\startIcon.png'

function New-RoundedPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

$source = New-Object System.Drawing.Bitmap 512, 512
$graphics = [System.Drawing.Graphics]::FromImage($source)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$graphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#FFF9EF'))

$tile = New-RoundedPath 26 26 460 460 118
$greenBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml('#147C67'))
$graphics.FillPath($greenBrush, $tile)

# A soft mint sun behind the running figure.
$mintBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(38, 223, 245, 234))
$graphics.FillEllipse($mintBrush, 104, 94, 310, 310)

$cream = [System.Drawing.ColorTranslator]::FromHtml('#FFF9EF')
$orange = [System.Drawing.ColorTranslator]::FromHtml('#FF8A45')
$creamPen = New-Object System.Drawing.Pen $cream, 27
$creamPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$creamPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$creamPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round

# Head
$orangeBrush = New-Object System.Drawing.SolidBrush $orange
$graphics.FillEllipse($orangeBrush, 272, 112, 68, 68)

# Torso, arms and legs in a mid-stride running pose.
$graphics.DrawLine($creamPen, 302, 210, 268, 286)
$graphics.DrawLine($creamPen, 302, 220, 364, 194)
$graphics.DrawLine($creamPen, 364, 194, 390, 158)
$graphics.DrawLine($creamPen, 302, 220, 244, 238)
$graphics.DrawLine($creamPen, 244, 238, 192, 202)
$graphics.DrawLine($creamPen, 268, 286, 330, 344)
$graphics.DrawLine($creamPen, 330, 344, 370, 398)
$graphics.DrawLine($creamPen, 268, 286, 204, 340)
$graphics.DrawLine($creamPen, 204, 340, 148, 334)

# Orange spark and a small motion arc at the bottom.
$sparkPen = New-Object System.Drawing.Pen $orange, 15
$sparkPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$sparkPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$graphics.DrawArc($sparkPen, 126, 354, 270, 112, 18, 112)
$graphics.FillEllipse($orangeBrush, 376, 106, 24, 24)

$targetPaths = @($appIcon, $entryIcon, $startIcon)
foreach ($targetPath in $targetPaths) {
    $directory = Split-Path -Parent $targetPath
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    $small = New-Object System.Drawing.Bitmap 192, 192
    $outGraphics = [System.Drawing.Graphics]::FromImage($small)
    $outGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $outGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $outGraphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $outGraphics.DrawImage($source, 0, 0, 192, 192)
    $small.Save($targetPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $outGraphics.Dispose()
    $small.Dispose()
    Write-Output "wrote $targetPath"
}

$sparkPen.Dispose()
$creamPen.Dispose()
$orangeBrush.Dispose()
$mintBrush.Dispose()
$greenBrush.Dispose()
$tile.Dispose()
$graphics.Dispose()
$source.Dispose()
