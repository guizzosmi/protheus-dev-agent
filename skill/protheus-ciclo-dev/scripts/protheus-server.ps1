<#
 protheus-server.ps1 - credenciais e URL do Protheus WebApp POR SERVIDOR do TDS (servers.json)
 Uso:
   -Listar                     lista os servidores do TDS e o que esta configurado
   -Atual                      JSON do servidor/ambiente atual do TDS (sem senha)  [uso do Claude]
   -Configurar [-Servidor X]   cria/altera URL, usuario, senha e flags do servidor (interativo)
   -Login [-Servidor X]        poe a SENHA na area de transferencia e devolve usuario/url/ambiente  [uso do Claude]
   -Clear                      limpa a area de transferencia
   -Remover -Servidor X        apaga a configuracao do servidor
 Opcional: -Workspace <pasta> (le .vscode\servers.json e protheus-dev.json do projeto)
#>
param(
  [switch]$Listar, [switch]$Atual, [switch]$Configurar, [switch]$Login, [switch]$Clear, [switch]$Remover,
  [string]$Servidor, [string]$Workspace = (Get-Location).Path
)
$ErrorActionPreference = 'Stop'
$store = Join-Path $env:USERPROFILE '.protheus\servidores'
New-Item -ItemType Directory -Force $store | Out-Null

function Get-ServersFile {
  $w = Join-Path $Workspace '.vscode\servers.json'
  if (Test-Path $w) { return $w }
  $g = Join-Path $env:USERPROFILE '.totvsls\servers.json'
  if (Test-Path $g) { return $g }
  throw 'servers.json do TDS nao encontrado (~\.totvsls\servers.json).'
}
function Get-Tds { Get-Content (Get-ServersFile) -Raw -Encoding UTF8 | ConvertFrom-Json }
function Get-Projeto {
  $p = Join-Path $Workspace 'protheus-dev.json'
  if (Test-Path $p) { try { return Get-Content $p -Raw -Encoding UTF8 | ConvertFrom-Json } catch {} }
  return $null
}
function Safe([string]$n) { ($n -replace '[^A-Za-z0-9_\-\.]', '_') }
function MetaPath($n) { Join-Path $store ((Safe $n) + '.json') }
function CredPath($n) { Join-Path $store ((Safe $n) + '.cred.xml') }
function Get-Meta($n) { $p = MetaPath $n; if (Test-Path $p) { Get-Content $p -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null } }

function Resolve-Servidor($tds) {
  $cfgs = @($tds.configurations)
  $proj = Get-Projeto
  $nome = $Servidor
  if (-not $nome -and $proj -and $proj.servidorTDS) { $nome = [string]$proj.servidorTDS }
  $srv = $null; $amb = $null; $origem = ''
  if ($nome) { $srv = $cfgs | Where-Object { $_.name -eq $nome } | Select-Object -First 1; $origem = 'parametro/projeto' }
  if (-not $srv -and $tds.connectedServer -and $tds.connectedServer.id) {
    $srv = $cfgs | Where-Object { $_.id -eq $tds.connectedServer.id } | Select-Object -First 1
    if ($tds.connectedServer.environment) { $amb = [string]$tds.connectedServer.environment }
    $origem = 'TDS conectado'
  }
  if (-not $srv -and $tds.lastConnectedServer) {
    $srv = $cfgs | Where-Object { $_.id -eq $tds.lastConnectedServer } | Select-Object -First 1
    $origem = 'TDS ultimo conectado'
  }
  if (-not $srv) { throw 'Nenhum servidor identificado. Conecte um servidor no TDS ou informe -Servidor.' }
  if ($proj -and $proj.ambiente) { $amb = [string]$proj.ambiente }
  if (-not $amb -and $srv.environment) { $amb = [string]$srv.environment }
  [pscustomobject]@{ srv = $srv; ambiente = $amb; origem = $origem; projeto = $proj }
}

function Show-Lista($tds) {
  $i = 0
  $last = $tds.lastConnectedServer
  foreach ($c in @($tds.configurations)) {
    $i++
    $m = Get-Meta $c.name
    $ok = if ((Test-Path (CredPath $c.name)) -and $m -and $m.webappUrl) { 'configurado' } elseif (Test-Path (CredPath $c.name)) { 'sem URL' } else { '-' }
    $mark = if ($c.id -eq $last) { '*' } else { ' ' }
    $prod = if ($m -and $m.producao) { ' [PRODUCAO]' } else { '' }
    '{0}{1,3}  {2,-30} amb.TDS: {3,-18} WebApp: {4}{5}' -f $mark, $i, $c.name, ([string]$c.environment), $ok, $prod
  }
  '  (* = ultimo servidor conectado no TDS)'
}

if ($Clear) { Set-Clipboard -Value ' '; 'clipboard limpo'; exit 0 }

$tds = Get-Tds

if ($Listar) { Show-Lista $tds; exit 0 }

if ($Atual) {
  $r = Resolve-Servidor $tds
  $m = Get-Meta $r.srv.name
  $o = [ordered]@{
    servidor = $r.srv.name; origem = $r.origem; endereco = ('{0}:{1}' -f $r.srv.address, $r.srv.port)
    ambiente = $r.ambiente; ambientesTDS = @($r.srv.environments | Where-Object { $_ })
    webappUrl = $(if ($m) { $m.webappUrl } else { $null })
    programaInicial = $(if ($m -and $m.programaInicial) { $m.programaInicial } else { 'SIGAMDI' })
    usuarioWebApp = $null; credencial = (Test-Path (CredPath $r.srv.name))
    producao = $(if ($m) { [bool]$m.producao } else { ($r.srv.name -match '(?i)prod') })
    empresa = $(if ($r.projeto) { $r.projeto.empresa } else { $null })
    filial = $(if ($r.projeto) { $r.projeto.filial } else { $null })
  }
  if ($o.credencial) { $o.usuarioWebApp = (Import-Clixml (CredPath $r.srv.name)).UserName }
  if (-not $o.credencial -or -not $o.webappUrl) { $o.acao = "Peca ao usuario: configurar-servidor.cmd (servidor $($r.srv.name))" }
  $o | ConvertTo-Json -Depth 3
  exit 0
}

if ($Login) {
  $r = Resolve-Servidor $tds
  $cp = CredPath $r.srv.name
  $m = Get-Meta $r.srv.name
  if (-not (Test-Path $cp) -or -not $m -or -not $m.webappUrl) { "ERRO: servidor $($r.srv.name) sem credencial/URL do WebApp. Peca ao usuario para rodar configurar-servidor.cmd"; exit 1 }
  $c = Import-Clixml $cp
  Set-Clipboard -Value $c.GetNetworkCredential().Password
  "servidor=$($r.srv.name)"; "usuario=$($c.UserName)"; "url=$($m.webappUrl)"; "ambiente=$($r.ambiente)"
  "programaInicial=$(if ($m.programaInicial) { $m.programaInicial } else { 'SIGAMDI' })"; "producao=$([bool]$m.producao)"
  'senha=na area de transferencia (Ctrl+V no campo Senha; depois rode -Clear)'
  exit 0
}

if ($Remover) {
  if (-not $Servidor) { 'Informe -Servidor'; exit 1 }
  Remove-Item (CredPath $Servidor), (MetaPath $Servidor) -ErrorAction SilentlyContinue
  "configuracao de $Servidor removida"; exit 0
}

if ($Configurar) {
  $cfgs = @($tds.configurations)
  Write-Host ''; Write-Host 'Servidores do TDS' -ForegroundColor Cyan
  Show-Lista $tds | ForEach-Object { Write-Host $_ }
  if ($Servidor) { $srv = $cfgs | Where-Object { $_.name -eq $Servidor } | Select-Object -First 1 }
  while (-not $srv) {
    $n = Read-Host "`nNumero do servidor (Enter = ultimo conectado)"
    if ([string]::IsNullOrWhiteSpace($n)) { $srv = $cfgs | Where-Object { $_.id -eq $tds.lastConnectedServer } | Select-Object -First 1 }
    elseif ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $cfgs.Count) { $srv = $cfgs[[int]$n - 1] }
  }
  $m = Get-Meta $srv.name
  Write-Host ''; Write-Host ("Configurando: " + $srv.name + "  (" + $srv.address + ":" + $srv.port + ")") -ForegroundColor Cyan

  $urlAtual = if ($m) { $m.webappUrl } else { '' }
  $url = Read-Host "URL do WebApp [$urlAtual]"
  if ([string]::IsNullOrWhiteSpace($url)) { $url = $urlAtual }
  if ($url -and $url -notmatch '^https?://') { $url = 'https://' + $url }

  $progAtual = if ($m -and $m.programaInicial) { $m.programaInicial } else { 'SIGAMDI' }
  $prog = Read-Host "Programa inicial [$progAtual]"; if ([string]::IsNullOrWhiteSpace($prog)) { $prog = $progAtual }

  $prodAtual = if ($m) { [bool]$m.producao } else { ($srv.name -match '(?i)prod') }
  $p = Read-Host ("E PRODUCAO? (s/n) [" + $(if ($prodAtual) { 's' } else { 'n' }) + "]")
  $prod = if ([string]::IsNullOrWhiteSpace($p)) { $prodAtual } else { $p -match '^[sSyY]' }

  $cp = CredPath $srv.name
  $temCred = Test-Path $cp
  $cliCred = Join-Path $env:USERPROFILE ('.totvsls\cli-cred-' + $srv.name + '.xml')
  $legados = @(Get-ChildItem (Join-Path $env:USERPROFILE '.protheus') -Filter '*.cred.xml' -File -ErrorAction SilentlyContinue)
  Write-Host ''
  Write-Host 'Senha do WebApp:' -ForegroundColor Cyan
  if ($temCred) { Write-Host '  [Enter] manter a atual' }
  Write-Host '  [1] digitar usuario e senha'
  if (Test-Path $cliCred) { Write-Host '  [2] usar a mesma credencial do TDS/CLI deste servidor' }
  if ($legados.Count) { Write-Host ('  [3] copiar de perfil antigo (' + (($legados | ForEach-Object { $_.BaseName -replace '\.cred$','' }) -join ', ') + ')') }
  $op = Read-Host '  Opcao'
  $novaCred = $null
  if ($op -eq '2' -and (Test-Path $cliCred)) { $novaCred = Import-Clixml $cliCred }
  elseif ($op -eq '3' -and $legados.Count) {
    $nome = Read-Host '  Nome do perfil'
    $lp = Join-Path $env:USERPROFILE ('.protheus\' + $nome + '.cred.xml')
    if (Test-Path $lp) { $novaCred = Import-Clixml $lp } else { Write-Host '  perfil nao encontrado' -ForegroundColor Red }
  }
  elseif ($op -eq '1' -or (-not $temCred)) {
    $uAtual = if ($temCred) { (Import-Clixml $cp).UserName } elseif ($srv.username) { $srv.username } else { 'admin' }
    $u = Read-Host "  Usuario [$uAtual]"; if ([string]::IsNullOrWhiteSpace($u)) { $u = $uAtual }
    $p1 = Read-Host '  Senha' -AsSecureString
    $p2 = Read-Host '  Confirme a senha' -AsSecureString
    $b1 = (New-Object System.Management.Automation.PSCredential('x',$p1)).GetNetworkCredential().Password
    $b2 = (New-Object System.Management.Automation.PSCredential('x',$p2)).GetNetworkCredential().Password
    if ($b1 -ne $b2 -or $b1.Length -eq 0) { $b1=$null; $b2=$null; Write-Host 'Senhas nao conferem ou vazias. Nada gravado.' -ForegroundColor Red; Read-Host 'Enter para sair'; exit 1 }
    $b1=$null; $b2=$null
    $novaCred = New-Object System.Management.Automation.PSCredential($u, $p1)
  }
  if ($novaCred) { $novaCred | Export-Clixml -Path $cp }

  [ordered]@{ servidor = $srv.name; id = $srv.id; webappUrl = $url; programaInicial = $prog; producao = [bool]$prod; atualizado = (Get-Date).ToString('s') } |
    ConvertTo-Json | Set-Content (MetaPath $srv.name) -Encoding UTF8

  Write-Host ''
  Write-Host ("OK: " + $srv.name + " | URL: " + $url + " | producao: " + [bool]$prod + " | credencial: " + (Test-Path $cp)) -ForegroundColor Green
  $mais = Read-Host 'Configurar outro servidor? (s/N)'
  if ($mais -match '^[sS]') { & $PSCommandPath -Configurar -Workspace $Workspace } 
  exit 0
}

Get-Help $PSCommandPath
