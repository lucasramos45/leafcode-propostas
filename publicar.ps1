# publicar.ps1 -- prepara o repositorio local e publica no GitHub Pages.
#
# Rode dentro de D:\01 Projetos\leafcode-propostas, no PowerShell:
#
#     cd "D:\01 Projetos\leafcode-propostas"
#     .\publicar.ps1
#
# Requisitos: git e GitHub CLI autenticado (gh auth login).
# Se o PowerShell reclamar de execucao de script:
#     Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#
# Pode rodar mais de uma vez: cada etapa checa o estado antes de agir.

# Comandos externos (git, gh) sinalizam falha por codigo de saida, nao por
# excecao -- por isso o script checa $LASTEXITCODE em vez de usar try/catch.
$ErrorActionPreference = "Continue"

$Usuario = "lucasramos45"
$Repo    = "leafcode-propostas"
$Raiz    = $PSScriptRoot
$Bundle  = Join-Path (Split-Path $Raiz -Parent) "$Repo.bundle"

function Parar($mensagem) {
    Write-Host ""
    Write-Host "FALHOU: $mensagem" -ForegroundColor Red
    Write-Host "Nada foi desfeito. Corrija e rode o script de novo." -ForegroundColor Red
    exit 1
}

Set-Location $Raiz

# ---------------------------------------------------------------- 1. historico
Write-Host "`n[1/5] Historico local" -ForegroundColor Green

git rev-parse --verify HEAD *> $null
$TemHistorico = ($LASTEXITCODE -eq 0)

if ($TemHistorico) {
    Write-Host "Repositorio local ja restaurado -- nada a fazer aqui."
} else {
    if (-not (Test-Path $Bundle)) { Parar "bundle nao encontrado em $Bundle" }

    if (Test-Path (Join-Path $Raiz ".git")) {
        Remove-Item -Recurse -Force (Join-Path $Raiz ".git")
    }

    $Temp = Join-Path (Split-Path $Raiz -Parent) "_bundle_tmp"
    if (Test-Path $Temp) { Remove-Item -Recurse -Force $Temp }

    git clone --quiet --branch main $Bundle $Temp
    if ($LASTEXITCODE -ne 0) { Parar "nao consegui clonar o bundle" }

    Move-Item (Join-Path $Temp ".git") (Join-Path $Raiz ".git")
    Remove-Item -Recurse -Force $Temp
    Write-Host "Historico restaurado do bundle."
}

git config core.autocrlf false
git config user.name  "Lucas Ramos"
git config user.email "bezerralucasvincios@gmail.com"

# ------------------------------------------------------- 2. arvore de trabalho
Write-Host "`n[2/5] Estado dos arquivos" -ForegroundColor Green
git log --oneline
git status --short

$Sujo = git status --porcelain
if ($Sujo) {
    Write-Host "Ha alteracoes nao commitadas -- commitando." -ForegroundColor Yellow
    git add -A
    git commit -q -m "fix(publicar): checa codigo de saida do gh em vez de try/catch" `
        -m "No PowerShell, comando externo que falha nao lanca excecao: o try/catch anterior dava o repositorio como existente e pulava a criacao, fazendo o push apontar para um repositorio inexistente."
    if ($LASTEXITCODE -ne 0) { Parar "nao consegui commitar as alteracoes pendentes" }
}

# ------------------------------------------------------------- 3. repo remoto
Write-Host "`n[3/5] Repositorio no GitHub" -ForegroundColor Green

gh repo view "$Usuario/$Repo" --json name *> $null
if ($LASTEXITCODE -eq 0) {
    Write-Host "Repositorio $Usuario/$Repo ja existe."
} else {
    Write-Host "Criando $Usuario/$Repo (publico)..."
    gh repo create "$Usuario/$Repo" --public `
        --description "Propostas comerciais da Leaf Code, publicadas com acesso por senha."
    if ($LASTEXITCODE -ne 0) { Parar "gh repo create falhou -- confira 'gh auth status'" }
}

git remote remove origin *> $null
git remote add origin "https://github.com/$Usuario/$Repo.git"
if ($LASTEXITCODE -ne 0) { Parar "nao consegui configurar o remote origin" }

# ------------------------------------------------------------------- 4. push
Write-Host "`n[4/5] Enviando os commits" -ForegroundColor Green
git push -u origin main
if ($LASTEXITCODE -ne 0) { Parar "git push falhou" }

# ------------------------------------------------------------------- 5. Pages
Write-Host "`n[5/5] GitHub Pages" -ForegroundColor Green

gh api "repos/$Usuario/$Repo/pages" *> $null
if ($LASTEXITCODE -eq 0) {
    Write-Host "Pages ja estava ativo."
} else {
    gh api -X POST "repos/$Usuario/$Repo/pages" `
        -f "source[branch]=main" -f "source[path]=/" *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Nao consegui ativar o Pages pela API." -ForegroundColor Yellow
        Write-Host "Ative na mao: Settings > Pages > Source: Deploy from a branch > main > / (root)" -ForegroundColor Yellow
    } else {
        Write-Host "Pages ativado."
    }
}

$Link = "https://$Usuario.github.io/$Repo/essencias-e-mimos/"

Write-Host "`n=======================================================" -ForegroundColor Green
Write-Host " Pronto. O link entra no ar em cerca de 1 minuto:"
Write-Host ""
Write-Host "   $Link" -ForegroundColor Cyan
Write-Host ""
Write-Host " A senha esta em SENHAS.local.md (fora do versionamento)."
Write-Host " Mande o link e a senha em mensagens separadas."
Write-Host "=======================================================`n" -ForegroundColor Green
