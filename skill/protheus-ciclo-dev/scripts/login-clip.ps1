# Login Protheus WebApp para o Claude Code.
# Sem -Clear: coloca a SENHA do perfil na area de transferencia e devolve so o usuario.
#   powershell -NoProfile -File "$env:USERPROFILE\.protheus\login-clip.ps1" -Perfil camisc-admin
# -Clear: limpa a area de transferencia.
param([string]$Perfil = 'padrao', [switch]$Clear)
if ($Clear) { Set-Clipboard -Value ' '; Write-Output 'clipboard limpo'; exit 0 }
$cred = Join-Path $env:USERPROFILE (".protheus\" + $Perfil + ".cred.xml")
if (-not (Test-Path $cred)) { Write-Output "ERRO: credencial '$Perfil' nao encontrada ($cred). Peca ao usuario para rodar criar-credencial.cmd"; exit 1 }
$c = Import-Clixml $cred
Set-Clipboard -Value $c.GetNetworkCredential().Password
Write-Output ("usuario=" + $c.UserName)
