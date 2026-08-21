# publicar.ps1 -- prepara o repositorio local e publica no GitHub Pages.
#
# Rode uma vez, dentro de D:\01 Projetos\leafcode-propostas, no PowerShell:
#
#     cd "D:\01 Projetos\leafcode-propostas"
#     .\publicar.ps1
#
# Requisitos: git e GitHub CLI autenticado (gh auth login).
# Se o PowerShell reclamar de execucao de script:
#     Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

$ErrorActionPreference = "Stop"

$Usuario = "lucasramos45"
$Repo    = "leafcode-propostas"
$Raiz    = $PSScriptRoot
$Bundle  = Join-Path (Split-Path $Raiz -Parent) "$Repo.bundle"

Write-Host "`n[1/5] Restaurando o historico a partir do bundle" -ForegroundColor Green

if (-not (Test-Path $Bundle)) {
    throw "Bundle nao encontrado em $Bundle"
}

# O .git criado dentro da pasta montada ficou incompleto: descarta e recria.
if (Test-Path (Join-Path $Raiz ".git")) {
    Remove-Item -Recurse -Force (Join-Path $Raiz ".git")
}

$Temp = Join-Path (Split-Path $Raiz -Parent) "_bundle_tmp"
if (Test-Path $Temp) { Remove-Item -Recurse -Force $Temp }

git clone --quiet --branch main $Bundle $Temp
Move-Item (Join-Path $Temp ".git") (Join-Path $Raiz ".git")
Remove-Item -Recurse -Force $Temp

Set-Location $Raiz
git remote remove origin 2>$null
git config core.autocrlf false
git config user.name  "Lucas Ramos"
git config user.email "desenvolvimento@facilinfoma.com.br"

Write-Host "`n[2/5] Estado do repositorio" -ForegroundColor Green
git log --oneline
git status --short --branch

$Sujo = git status --porcelain
if ($Sujo) {
    Write-Host "`nAtencao: ha diferencas entre os arquivos e o ultimo commit." -ForegroundColor Yellow
    Write-Host "Confira com 'git diff' antes de seguir. Abortando." -ForegroundColor Yellow
    exit 1
}

Write-Host "`n[3/5] Criando o repositorio no GitHub" -ForegroundColor Green
$Existe = $true
try { gh repo view "$Usuario/$Repo" --json name | Out-Null } catch { $Existe = $false }

if ($Existe) {
    Write-Host "Repositorio ja existe -- apenas configurando o remote." -ForegroundColor Yellow
    git remote add origin "https://github.com/$Usuario/$Repo.git"
} else {
    gh repo create "$Usuario/$Repo" --public --source=. --remote=origin `
        --description "Propostas comerciais da Leaf Code, publicadas com acesso por senha."
}

Write-Host "`n[4/5] Enviando os commits" -ForegroundColor Green
git push -u origin main

Write-Host "`n[5/5] Ligando o GitHub Pages" -ForegroundColor Green
try {
    gh api -X POST "repos/$Usuario/$Repo/pages" `
        -f "source[branch]=main" -f "source[path]=/" | Out-Null
    Write-Host "Pages ativado."
} catch {
    Write-Host "Pages provavelmente ja estava ativo. Confira em Settings > Pages." -ForegroundColor Yellow
}

$Link = "https://$Usuario.github.io/$Repo/essencias-e-mimos/"

Write-Host "`n=======================================================" -ForegroundColor Green
Write-Host " Pronto. O link fica no ar em cerca de 1 minuto:"
Write-Host ""
Write-Host "   $Link" -ForegroundColor Cyan
Write-Host ""
Write-Host " Senha da proposta: SUA_SENHA"
Write-Host " Mande o link e a senha para o cliente em mensagens separadas."
Write-Host "=======================================================`n" -ForegroundColor Green
