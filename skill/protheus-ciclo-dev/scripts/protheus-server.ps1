<#
 protheus-server.ps1 - credenciais e URL do Protheus WebApp POR SERVIDOR do TDS (servers.json)
 Cada servidor pode ter VARIOS usuarios do WebApp; um deles e o PADRAO.
 Uso:
   -Listar                              lista os servidores do TDS, usuarios cadastrados e o padrao
   -Atual                               JSON do servidor/ambiente atual do TDS e usuarios (sem senha)  [uso do Claude]
   -Configurar [-Servidor X]            cria/altera URL, flags e usuarios (cadastrar, alterar senha, trocar padrao, remover)
   -Login [-Servidor X] [-Usuario Y]    poe a SENHA na area de transferencia e devolve usuario/url/ambiente  [uso do Claude]
                                        sem -Usuario usa o usuario PADRAO do servidor
   -Padrao -Servidor X -Usuario Y       define o usuario padrao do servidor
   -Clear                               limpa a area de transferencia
   -Remover -Servidor X [-Usuario Y]    apaga um usuario (com -Usuario) ou toda a configuracao do servidor
 Opcional: -Workspace <pasta> (le .vscode\servers.json e protheus-dev.json do projeto)
#>
param(
  [switch]$Listar, [switch]$Atual, [switch]$Configurar, [switch]$Login, [switch]$Clear, [switch]$Remover, [switch]$Padrao,
  [string]$Servidor, [string]$Usuario, [string]$Workspace = (Get-Location).Path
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
function LegacyCredPath($n) { Join-Path $store ((Safe $n) + '.cred.xml') }
function CredPath($n, $u) { Join-Path $store ((Safe $n) + '__' + (Safe $u) + '.cred.xml') }
function Get-Meta($n) { $p = MetaPath $n; if (Test-Path $p) { Get-Content $p -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null } }
function Save-Meta($n, $h) { ([pscustomobject]$h) | ConvertTo-Json | Set-Content (MetaPath $n) -Encoding UTF8 }
function Meta-Hash($srv) {
  # hashtable com a configuracao atual do servidor (para regravar sem perder campos)
  $m = Get-Meta $srv.name
  [ordered]@{
    servidor = $srv.name; id = $srv.id
    webappUrl = $(if ($m) { $m.webappUrl } else { $null })
    programaInicial = $(if ($m -and $m.programaInicial) { $m.programaInicial } else { 'SIGAMDI' })
    producao = $(if ($m) { [bool]$m.producao } else { ($srv.name -match '(?i)prod') })
    usuarioPadrao = $(if ($m -and $m.usuarioPadrao) { [string]$m.usuarioPadrao } else { $null })
    atualizado = (Get-Date).ToString('s')
  }
}
function Migrate-Legado($n) {
  # versao anterior: 1 credencial por servidor em <SERVIDOR>.cred.xml -> vira um usuario (e o padrao)
  $lp = LegacyCredPath $n
  if (-not (Test-Path $lp)) { return }
  try { $c = Import-Clixml $lp } catch { return }
  $np = CredPath $n $c.UserName
  if (-not (Test-Path $np)) { Move-Item $lp $np -Force } else { Remove-Item $lp -Force }
  $m = Get-Meta $n
  if ($m -and -not $m.usuarioPadrao) {
    $h = [ordered]@{}; $m.PSObject.Properties | ForEach-Object { $h[$_.Name] = $_.Value }; $h['usuarioPadrao'] = $c.UserName
    Save-Meta $n $h
  }
}
function Get-Usuarios($n) {
  Migrate-Legado $n
  $pref = (Safe $n) + '__'
  @(Get-ChildItem $store -Filter '*.cred.xml' -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Name.StartsWith($pref) } |
    ForEach-Object { try { $c = Import-Clixml $_.FullName; [pscustomobject]@{ usuario = $c.UserName; arquivo = $_.FullName } } catch {} } |
    Sort-Object usuario)
}
function Get-Padrao($n) {
  $us = @(Get-Usuarios $n)
  if ($us.Count -eq 0) { return $null }
  $m = Get-Meta $n
  if ($m -and $m.usuarioPadrao) {
    $p = $us | Where-Object { $_.usuario -eq [string]$m.usuarioPadrao } | Select-Object -First 1
    if ($p) { return $p }
  }
  return $us[0]
}
function Find-Usuario($n, $u) { Get-Usuarios $n | Where-Object { $_.usuario -eq $u } | Select-Object -First 1 }
function Set-Padrao($srv, $u) { $h = Meta-Hash $srv; $h['usuarioPadrao'] = $u; Save-Meta $srv.name $h }
function Read-Senha {
  $p1 = Read-Host '  Senha' -AsSecureString
  $p2 = Read-Host '  Confirme a senha' -AsSecureString
  $b1 = (New-Object System.Management.Automation.PSCredential('x',$p1)).GetNetworkCredential().Password
  $b2 = (New-Object System.Management.Automation.PSCredential('x',$p2)).GetNetworkCredential().Password
  $ok = ($b1 -eq $b2 -and $b1.Length -gt 0); $b1 = $null; $b2 = $null
  if (-not $ok) { Write-Host '  Senhas nao conferem ou vazias. Nada gravado.' -ForegroundColor Red; return $null }
  return $p1
}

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
    $us = @(Get-Usuarios $c.name)
    $pd = Get-Padrao $c.name
    $ok = if ($us.Count -and $m -and $m.webappUrl) { 'configurado' } elseif ($us.Count) { 'sem URL' } else { '-' }
    $mark = if ($c.id -eq $last) { '*' } else { ' ' }
    $prod = if ($m -and $m.producao) { ' [PRODUCAO]' } else { '' }
    $usu = if ($us.Count) { ('  usuarios: ' + (($us | ForEach-Object { if ($pd -and $_.usuario -eq $pd.usuario) { $_.usuario + ' (padrao)' } else { $_.usuario } }) -join ', ')) } else { '' }
    '{0}{1,3}  {2,-30} amb.TDS: {3,-18} WebApp: {4}{5}{6}' -f $mark, $i, $c.name, ([string]$c.environment), $ok, $prod, $usu
  }
  '  (* = ultimo servidor conectado no TDS)'
}
function Show-Usuarios($srv) {
  $us = @(Get-Usuarios $srv.name); $pd = Get-Padrao $srv.name
  if (-not $us.Count) { Write-Host '  (nenhum usuario cadastrado)'; return $us }
  $i = 0
  foreach ($u in $us) { $i++; Write-Host ('  {0}) {1}{2}' -f $i, $u.usuario, $(if ($pd -and $u.usuario -eq $pd.usuario) { '  (padrao)' } else { '' })) }
  return $us
}
function Escolher($us, $titulo) {
  while ($true) {
    $n = Read-Host $titulo
    if ([string]::IsNullOrWhiteSpace($n)) { return $null }
    if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $us.Count) { return $us[[int]$n - 1] }
  }
}
function Perguntar-Padrao($srv) {
  # sempre que um usuario novo e cadastrado e ha mais de um, pergunta qual sera o padrao
  $us = @(Get-Usuarios $srv.name)
  if ($us.Count -eq 1) { Set-Padrao $srv $us[0].usuario; Write-Host ("  " + $us[0].usuario + " e o usuario padrao (unico cadastrado).") -ForegroundColor Green; return }
  $pd = Get-Padrao $srv.name
  Write-Host ''; Write-Host 'Qual sera o usuario PADRAO deste servidor?' -ForegroundColor Cyan
  $null = Show-Usuarios $srv
  $e = Escolher $us ("  Numero (Enter = manter " + $pd.usuario + ")")
  $novo = if ($e) { $e.usuario } else { $pd.usuario }
  Set-Padrao $srv $novo
  Write-Host ("  Padrao: " + $novo) -ForegroundColor Green
}
function Cadastrar-Usuario($srv) {
  $cliCred = Join-Path $env:USERPROFILE ('.totvsls\cli-cred-' + $srv.name + '.xml')
  $legados = @(Get-ChildItem (Join-Path $env:USERPROFILE '.protheus') -Filter '*.cred.xml' -File -ErrorAction SilentlyContinue)
  Write-Host ''; Write-Host 'Novo usuario do WebApp:' -ForegroundColor Cyan
  Write-Host '  [1] digitar usuario e senha'
  if (Test-Path $cliCred) { Write-Host '  [2] usar a mesma credencial do TDS/CLI deste servidor' }
  if ($legados.Count) { Write-Host ('  [3] copiar de perfil antigo (' + (($legados | ForEach-Object { $_.BaseName -replace '\.cred$','' }) -join ', ') + ')') }
  $op = Read-Host '  Opcao [1]'
  $cred = $null
  if ($op -eq '2' -and (Test-Path $cliCred)) { $cred = Import-Clixml $cliCred }
  elseif ($op -eq '3' -and $legados.Count) {
    $nome = Read-Host '  Nome do perfil'
    $lp = Join-Path $env:USERPROFILE ('.protheus\' + $nome + '.cred.xml')
    if (Test-Path $lp) { $cred = Import-Clixml $lp } else { Write-Host '  perfil nao encontrado' -ForegroundColor Red }
  }
  else {
    $u = ''
    while ([string]::IsNullOrWhiteSpace($u)) { $u = Read-Host '  Usuario' }
    $u = $u.Trim()
    if (Find-Usuario $srv.name $u) {
      $r = Read-Host "  $u ja esta cadastrado neste servidor. Substituir a senha? (s/N)"
      if ($r -notmatch '^[sS]') { return $false }
    }
    $sec = Read-Senha
    if ($sec) { $cred = New-Object System.Management.Automation.PSCredential($u, $sec) }
  }
  if (-not $cred) { return $false }
  $cred | Export-Clixml -Path (CredPath $srv.name $cred.UserName)
  Write-Host ("  Usuario " + $cred.UserName + " gravado.") -ForegroundColor Green
  Perguntar-Padrao $srv
  return $true
}
function Cadastrar-Varios($srv) {
  # cadastra um usuario e, a cada cadastro, pergunta se quer cadastrar outro
  $algum = $false
  while ($true) {
    if (Cadastrar-Usuario $srv) { $algum = $true }
    $r = Read-Host ("`nCadastrar outro usuario em " + $srv.name + "? (s/N)")
    if ($r -notmatch '^[sS]') { return $algum }
  }
}
function Menu-Usuarios($srv) {
  if (-not @(Get-Usuarios $srv.name).Count) {
    if (-not (Cadastrar-Varios $srv)) { Write-Host '  Nenhum usuario gravado.' -ForegroundColor Yellow }
    return
  }
  while ($true) {
    Write-Host ''; Write-Host ('Usuarios do WebApp em ' + $srv.name + ':') -ForegroundColor Cyan
    $us = @(Show-Usuarios $srv)
    if (-not $us.Count) { if (-not (Cadastrar-Varios $srv)) { Write-Host '  Nenhum usuario gravado.' -ForegroundColor Yellow }; return }
    Write-Host '  [N] cadastrar outro usuario   [S] alterar senha   [P] trocar o padrao   [R] remover usuario   [Enter] concluir'
    $op = (Read-Host '  Opcao').Trim().ToUpper()
    switch ($op) {
      ''  { return }
      'N' { $null = Cadastrar-Varios $srv }
      'S' {
        $e = Escolher $us '  Numero do usuario (Enter = cancelar)'
        if ($e) { $sec = Read-Senha; if ($sec) { (New-Object System.Management.Automation.PSCredential($e.usuario, $sec)) | Export-Clixml -Path $e.arquivo; Write-Host '  Senha alterada.' -ForegroundColor Green } }
      }
      'P' {
        $e = Escolher $us '  Numero do novo padrao (Enter = cancelar)'
        if ($e) { Set-Padrao $srv $e.usuario; Write-Host ('  Padrao: ' + $e.usuario) -ForegroundColor Green }
      }
      'R' {
        $e = Escolher $us '  Numero do usuario a remover (Enter = cancelar)'
        if ($e -and ((Read-Host ("  Remover " + $e.usuario + "? (s/N)")) -match '^[sS]')) {
          Remove-Item $e.arquivo -Force
          $pd = (Get-Meta $srv.name).usuarioPadrao
          $rest = @(Get-Usuarios $srv.name)
          if ($pd -eq $e.usuario) {
            if ($rest.Count -eq 1) { Set-Padrao $srv $rest[0].usuario; Write-Host ('  Padrao agora: ' + $rest[0].usuario) -ForegroundColor Yellow }
            elseif ($rest.Count -gt 1) { Write-Host '  O usuario removido era o padrao.' -ForegroundColor Yellow; Perguntar-Padrao $srv }
            else { Set-Padrao $srv $null }
          }
        }
      }
    }
  }
}

if ($Clear) { Set-Clipboard -Value ' '; 'clipboard limpo'; exit 0 }

$tds = Get-Tds

if ($Listar) { Show-Lista $tds; exit 0 }

if ($Atual) {
  $r = Resolve-Servidor $tds
  $m = Get-Meta $r.srv.name
  $us = @(Get-Usuarios $r.srv.name); $pd = Get-Padrao $r.srv.name
  $o = [ordered]@{
    servidor = $r.srv.name; origem = $r.origem; endereco = ('{0}:{1}' -f $r.srv.address, $r.srv.port)
    ambiente = $r.ambiente; ambientesTDS = @($r.srv.environments | Where-Object { $_ })
    webappUrl = $(if ($m) { $m.webappUrl } else { $null })
    programaInicial = $(if ($m -and $m.programaInicial) { $m.programaInicial } else { 'SIGAMDI' })
    usuarioWebApp = $(if ($pd) { $pd.usuario } else { $null })
    usuarioPadrao = $(if ($pd) { $pd.usuario } else { $null })
    usuarios = @($us | ForEach-Object { $_.usuario })
    credencial = ($us.Count -gt 0)
    producao = $(if ($m) { [bool]$m.producao } else { ($r.srv.name -match '(?i)prod') })
    empresa = $(if ($r.projeto) { $r.projeto.empresa } else { $null })
    filial = $(if ($r.projeto) { $r.projeto.filial } else { $null })
  }
  if ($Usuario) {
    $f = Find-Usuario $r.srv.name $Usuario
    $o.usuarioWebApp = $(if ($f) { $f.usuario } else { $null })
    if (-not $f) { $o.acao = "Usuario $Usuario nao cadastrado no servidor $($r.srv.name). Peca ao usuario: configurar-servidor.cmd > [N] cadastrar outro usuario" }
  }
  if (-not $o.credencial -or -not $o.webappUrl) { $o.acao = "Peca ao usuario: configurar-servidor.cmd (servidor $($r.srv.name))" }
  $o | ConvertTo-Json -Depth 3
  exit 0
}

if ($Login) {
  $r = Resolve-Servidor $tds
  $m = Get-Meta $r.srv.name
  $us = @(Get-Usuarios $r.srv.name)
  if (-not $us.Count -or -not $m -or -not $m.webappUrl) { "ERRO: servidor $($r.srv.name) sem credencial/URL do WebApp. Peca ao usuario para rodar configurar-servidor.cmd"; exit 1 }
  $pd = Get-Padrao $r.srv.name
  if ($Usuario) {
    $sel = Find-Usuario $r.srv.name $Usuario
    if (-not $sel) {
      "ERRO: usuario $Usuario nao cadastrado no servidor $($r.srv.name). Usuarios cadastrados: " + (($us | ForEach-Object { if ($_.usuario -eq $pd.usuario) { $_.usuario + ' (padrao)' } else { $_.usuario } }) -join ', ') + '. Peca ao usuario para cadastrar com configurar-servidor.cmd > [N] cadastrar outro usuario'
      exit 1
    }
  } else { $sel = $pd }
  $c = Import-Clixml $sel.arquivo
  Set-Clipboard -Value $c.GetNetworkCredential().Password
  "servidor=$($r.srv.name)"; "usuario=$($c.UserName)"; "padrao=$($c.UserName -eq $pd.usuario)"; "url=$($m.webappUrl)"; "ambiente=$($r.ambiente)"
  "programaInicial=$(if ($m.programaInicial) { $m.programaInicial } else { 'SIGAMDI' })"; "producao=$([bool]$m.producao)"
  'senha=na area de transferencia (Ctrl+V no campo Senha; depois rode -Clear)'
  exit 0
}

if ($Padrao) {
  if (-not $Servidor -or -not $Usuario) { 'Informe -Servidor e -Usuario'; exit 1 }
  $srv = @($tds.configurations) | Where-Object { $_.name -eq $Servidor } | Select-Object -First 1
  if (-not $srv) { "servidor $Servidor nao encontrado no TDS"; exit 1 }
  $f = Find-Usuario $Servidor $Usuario
  if (-not $f) { "usuario $Usuario nao cadastrado em $Servidor"; exit 1 }
  Set-Padrao $srv $f.usuario; "padrao de $Servidor = $($f.usuario)"; exit 0
}

if ($Remover) {
  if (-not $Servidor) { 'Informe -Servidor'; exit 1 }
  if ($Usuario) {
    $f = Find-Usuario $Servidor $Usuario
    if (-not $f) { "usuario $Usuario nao cadastrado em $Servidor"; exit 1 }
    Remove-Item $f.arquivo -Force
    $m = Get-Meta $Servidor
    if ($m -and $m.usuarioPadrao -eq $f.usuario) {
      $rest = @(Get-Usuarios $Servidor)
      $srv = @($tds.configurations) | Where-Object { $_.name -eq $Servidor } | Select-Object -First 1
      if ($srv) { Set-Padrao $srv $(if ($rest.Count) { $rest[0].usuario } else { $null }) }
      "usuario $($f.usuario) removido de $Servidor; era o padrao - novo padrao: $(if ($rest.Count) { $rest[0].usuario } else { '(nenhum)' }) (troque com configurar-servidor.cmd > [P])"
    } else { "usuario $($f.usuario) removido de $Servidor" }
    exit 0
  }
  $null = Get-Usuarios $Servidor
  Get-ChildItem $store -Filter ((Safe $Servidor) + '__*.cred.xml') -File -ErrorAction SilentlyContinue | Remove-Item -Force
  Remove-Item (MetaPath $Servidor) -ErrorAction SilentlyContinue
  "configuracao de $Servidor removida"; exit 0
}

if ($Configurar) {
  $cfgs = @($tds.configurations)
  Write-Host ''; Write-Host 'Servidores do TDS' -ForegroundColor Cyan
  Show-Lista $tds | ForEach-Object { Write-Host $_ }
  $srv = $null
  if ($Servidor) { $srv = $cfgs | Where-Object { $_.name -eq $Servidor } | Select-Object -First 1 }
  while (-not $srv) {
    $n = Read-Host "`nNumero do servidor (Enter = ultimo conectado)"
    if ([string]::IsNullOrWhiteSpace($n)) { $srv = $cfgs | Where-Object { $_.id -eq $tds.lastConnectedServer } | Select-Object -First 1 }
    elseif ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $cfgs.Count) { $srv = $cfgs[[int]$n - 1] }
  }
  $null = Get-Usuarios $srv.name   # migra credencial da versao anterior, se houver
  $h = Meta-Hash $srv
  Write-Host ''; Write-Host ("Configurando: " + $srv.name + "  (" + $srv.address + ":" + $srv.port + ")") -ForegroundColor Cyan

  $url = Read-Host ("URL do WebApp [" + $h.webappUrl + "]")
  if ([string]::IsNullOrWhiteSpace($url)) { $url = $h.webappUrl }
  if ($url -and $url -notmatch '^https?://') { $url = 'https://' + $url }
  $h.webappUrl = $url

  $prog = Read-Host ("Programa inicial [" + $h.programaInicial + "]"); if (-not [string]::IsNullOrWhiteSpace($prog)) { $h.programaInicial = $prog }

  $p = Read-Host ("E PRODUCAO? (s/n) [" + $(if ($h.producao) { 's' } else { 'n' }) + "]")
  if (-not [string]::IsNullOrWhiteSpace($p)) { $h.producao = ($p -match '^[sSyY]') }
  Save-Meta $srv.name $h

  Menu-Usuarios $srv

  $pd = Get-Padrao $srv.name
  Write-Host ''
  Write-Host ("OK: " + $srv.name + " | URL: " + $h.webappUrl + " | producao: " + [bool]$h.producao + " | usuarios: " + ((@(Get-Usuarios $srv.name) | ForEach-Object { $_.usuario }) -join ', ')) -ForegroundColor Green
  if ($pd) { Write-Host ("    padrao: " + $pd.usuario) -ForegroundColor Green }
  $mais = Read-Host 'Configurar outro servidor? (s/N)'
  if ($mais -match '^[sS]') { & $PSCommandPath -Configurar -Workspace $Workspace }
  exit 0
}

Get-Help $PSCommandPath
