# Instalador - pacote protheus-dev-agent (Claude Code + Protheus WebApp)
param([string]$Workspace, [switch]$SemSkillsTotvs)
$ErrorActionPreference = 'Continue'
$base = $PSScriptRoot
function OK($m){ Write-Host "  [OK] $m" -ForegroundColor Green }
function AV($m){ Write-Host "  [!]  $m" -ForegroundColor Yellow }
function ER($m){ Write-Host "  [X]  $m" -ForegroundColor Red }
function TIT($m){ Write-Host ''; Write-Host $m -ForegroundColor Cyan }

TIT '1/6 VS Code e extensoes'
$code = (Get-Command code -ErrorAction SilentlyContinue).Source
if (-not $code) { $c2 = Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin\code.cmd'; if (Test-Path $c2) { $code = $c2 } }
if (-not $code) { ER 'VS Code (comando "code") nao encontrado. Instale o VS Code e rode de novo.' }
else {
  $inst = & $code --list-extensions 2>$null
  foreach ($ext in @('anthropic.claude-code','TOTVS.tds-vscode','thimo.integrated-browser-mcp')) {
    if ($inst -match [regex]::Escape($ext)) { OK "$ext ja instalada" }
    else { & $code --install-extension $ext --force | Out-Null; if ($LASTEXITCODE -eq 0) { OK "$ext instalada" } else { ER "falha ao instalar $ext" } }
  }
}

TIT '2/6 Claude Code (CLI)'
$claude = (Get-Command claude -ErrorAction SilentlyContinue).Source
if ($claude) { OK ("claude encontrado: " + (& claude --version 2>$null)) }
else { AV 'CLI "claude" nao encontrado. A extensao do VS Code funciona, mas para o comando "claude mcp list" instale o Claude Code CLI (ver docs/instalacao.md).' }

TIT '3/6 Skills oficiais TOTVS (engpro-advpl-tlpp-skills)'
$skillsDir = Join-Path $env:USERPROFILE '.claude\skills'
New-Item -ItemType Directory -Force $skillsDir | Out-Null
if ($SemSkillsTotvs) { AV 'pulado (-SemSkillsTotvs)' }
else {
  $repo = Join-Path $env:USERPROFILE 'ferramentas\engpro-advpl-tlpp-skills'
  New-Item -ItemType Directory -Force (Split-Path $repo) | Out-Null
  if (Get-Command git -ErrorAction SilentlyContinue) {
    if (Test-Path (Join-Path $repo '.git')) { git -C $repo pull --quiet; OK 'repositorio atualizado' }
    else { git clone --quiet https://github.com/totvs/engpro-advpl-tlpp-skills $repo; OK 'repositorio clonado' }
  } else {
    $zip = Join-Path $env:TEMP 'engpro-skills.zip'
    try {
      Invoke-WebRequest 'https://github.com/totvs/engpro-advpl-tlpp-skills/archive/refs/heads/main.zip' -OutFile $zip -UseBasicParsing
      $tmp = Join-Path $env:TEMP 'engpro-skills'; Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
      Expand-Archive $zip $tmp -Force
      $src = Get-ChildItem $tmp -Directory | Select-Object -First 1
      if (Test-Path $repo) { Remove-Item $repo -Recurse -Force }
      Move-Item $src.FullName $repo; OK 'repositorio baixado (zip)'
    } catch { ER "nao consegui baixar as skills TOTVS: $($_.Exception.Message)" }
  }
  $col = Join-Path $repo 'skills\advpl-tlpp'
  if (Test-Path $col) {
    Get-ChildItem $col -Directory | ForEach-Object { Copy-Item $_.FullName (Join-Path $skillsDir $_.Name) -Recurse -Force }
    OK ("skills TOTVS copiadas para $skillsDir (" + (Get-ChildItem $col -Directory).Count + ' pastas)')
  } else { ER "pasta $col nao encontrada" }
}

TIT '4/6 Skill protheus-ciclo-dev'
$dst = Join-Path $skillsDir 'protheus-ciclo-dev'
Copy-Item (Join-Path $base 'skill\protheus-ciclo-dev') $skillsDir -Recurse -Force
if (Test-Path (Join-Path $dst 'SKILL.md')) { OK "instalada em $dst" } else { ER 'falha ao copiar a skill' }

TIT '5/6 Credenciais do WebApp por servidor do TDS'
$pdir = Join-Path $env:USERPROFILE '.protheus'
New-Item -ItemType Directory -Force (Join-Path $pdir 'servidores') | Out-Null
Copy-Item (Join-Path $dst 'scripts\protheus-server.ps1') $pdir -Force
OK "script em $pdir\protheus-server.ps1"
$srvJson = Join-Path $env:USERPROFILE '.totvsls\servers.json'
if (Test-Path $srvJson) {
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $pdir 'protheus-server.ps1') -Listar
  $r = Read-Host '  Configurar URL/usuario/senha do WebApp de algum servidor agora? (S/n)'
  if ($r -notmatch '^[nN]') { & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $pdir 'protheus-server.ps1') -Configurar }
} else { AV 'servers.json do TDS nao encontrado: cadastre os servidores no TDS e depois rode configurar-servidor.cmd' }

TIT '6/6 Workspace e MCP'
if ($Workspace) {
  if (Test-Path $Workspace) {
    foreach ($f in @('CLAUDE.md','protheus-dev.json')) {
      $t = Join-Path $Workspace $f
      if (Test-Path $t) { AV "$f ja existe no workspace (nao sobrescrito)" } else { Copy-Item (Join-Path $base "templates\$f") $t; OK "$f copiado para o workspace" }
    }
  } else { ER "workspace $Workspace nao existe" }
} else { AV 'Sem -Workspace: copie templates\CLAUDE.md (e, se quiser fixar empresa/filial, templates\protheus-dev.json) para a raiz do projeto.' }
if ($claude) {
  $m = & claude mcp list 2>&1 | Out-String
  if ($m -match 'integrated-browser') { OK 'MCP integrated-browser registrado no Claude Code' }
  else { AV 'MCP integrated-browser ainda nao aparece em "claude mcp list". Reinicie o VS Code e rode o instalador de novo para conferir.' }
}

Write-Host ''
Write-Host 'Concluido. Reinicie o VS Code antes de usar.' -ForegroundColor Cyan
Write-Host 'Desligue o historico da area de transferencia do Windows (Win+V) para a senha nao ficar guardada.' -ForegroundColor Yellow
Read-Host 'Enter para fechar'
