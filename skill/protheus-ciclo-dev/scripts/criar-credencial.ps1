# Cria/atualiza credencial criptografada (DPAPI - so este usuario Windows nesta maquina abre).
param([string]$Perfil)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:USERPROFILE '.protheus'
New-Item -ItemType Directory -Force $dir | Out-Null
Write-Host ''
Write-Host 'Credencial Protheus WebApp (fica criptografada no Windows)' -ForegroundColor Cyan
if ([string]::IsNullOrWhiteSpace($Perfil)) {
  $Perfil = Read-Host 'Nome do perfil (ex.: camisc-admin, cliente-dev) [padrao]'
  if ([string]::IsNullOrWhiteSpace($Perfil)) { $Perfil = 'padrao' }
}
$Perfil = $Perfil -replace '[^A-Za-z0-9_\-]', '-'
$u = Read-Host 'Usuario Protheus [admin]'
if ([string]::IsNullOrWhiteSpace($u)) { $u = 'admin' }
$p1 = Read-Host 'Senha' -AsSecureString
$p2 = Read-Host 'Confirme a senha' -AsSecureString
$b1 = (New-Object System.Management.Automation.PSCredential('x',$p1)).GetNetworkCredential().Password
$b2 = (New-Object System.Management.Automation.PSCredential('x',$p2)).GetNetworkCredential().Password
if ($b1 -ne $b2 -or $b1.Length -eq 0) { Write-Host 'Senhas nao conferem ou vazias. Nada gravado.' -ForegroundColor Red; $b1=$null;$b2=$null; Read-Host 'Enter para sair'; exit 1 }
$b1 = $null; $b2 = $null
$file = Join-Path $dir ($Perfil + '.cred.xml')
New-Object System.Management.Automation.PSCredential($u, $p1) | Export-Clixml -Path $file
Write-Host ''
Write-Host "Gravado: $file" -ForegroundColor Green
Write-Host "Use no protheus-dev.json:  \"perfilCredencial\": \"$Perfil\"" -ForegroundColor Green
Read-Host 'Enter para fechar'
