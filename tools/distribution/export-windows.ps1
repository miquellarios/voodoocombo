param(
	[string]$Godot = "build\Godot_v4.7.2-stable_win64_console.exe",
	[string]$OAuthClientSecretPath = "$env:LOCALAPPDATA\VoodooCombo\google-oauth-client-secret.txt"
)

$ErrorActionPreference = "Stop"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$godotPath = Join-Path $repoRoot $Godot
$projectPath = Join-Path $repoRoot "project.godot"
$exportPath = Join-Path $repoRoot "build\VoodooCombo.exe"
$secretPath = [System.IO.Path]::GetFullPath($OAuthClientSecretPath)

if (-not (Test-Path -LiteralPath $godotPath -PathType Leaf)) {
	throw "No se encontró Godot en: $godotPath"
}
if (-not (Test-Path -LiteralPath $secretPath -PathType Leaf)) {
	throw "Guarda el secreto OAuth de escritorio en: $secretPath"
}

$secret = [System.IO.File]::ReadAllText($secretPath).Trim()
if ($secret -notmatch '^GOCSPX-[A-Za-z0-9_-]+$') {
	throw "El archivo de secreto OAuth no contiene un secreto de cliente de Google válido."
}

$originalBytes = [System.IO.File]::ReadAllBytes($projectPath)
$originalText = [System.IO.File]::ReadAllText($projectPath, [System.Text.Encoding]::UTF8)
$settingPattern = '(?m)^google_oauth_client_secret=""\s*$'
if ([System.Text.RegularExpressions.Regex]::Matches($originalText, $settingPattern).Count -ne 1) {
	throw "project.godot debe contener exactamente una línea google_oauth_client_secret vacía."
}
$replacement = 'google_oauth_client_secret="' + $secret + '"'
$evaluator = [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $replacement }
$exportText = [System.Text.RegularExpressions.Regex]::Replace($originalText, $settingPattern, $evaluator, 1)

try {
	[System.IO.File]::WriteAllText($projectPath, $exportText, [System.Text.UTF8Encoding]::new($false))
	Write-Host "Exportando VoodooCombo para Windows con OAuth de Google configurado..."
	& $godotPath --headless --path $repoRoot --export-release "Windows" $exportPath
	if ($LASTEXITCODE -ne 0) {
		throw "La exportación de Godot terminó con el código $LASTEXITCODE."
	}
	Write-Host "Exportación completada: $exportPath"
}
finally {
	[System.IO.File]::WriteAllBytes($projectPath, $originalBytes)
}
