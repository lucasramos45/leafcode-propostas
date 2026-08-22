# atualizar.ps1 -- corrige a autoria de todo o historico e publica as alteracoes.
#
#     cd "D:\01 Projetos\leafcode-propostas"
#     .\atualizar.ps1
#
# Faz, nesta ordem:
#   1. commita o que estiver alterado na pasta
#   2. reescreve o e-mail do autor e do committer em TODOS os commits
#   3. force push para o GitHub
#
# O passo 2 troca o hash de todos os commits. Como este repositorio tem um unico
# autor e ninguem mais clonou, o force push e seguro. Nao rode isso em um
# repositorio compartilhado com outras pessoas.

$ErrorActionPreference = "Continue"

$Usuario = "lucasramos45"
$Repo    = "leafcode-propostas"
$Nome    = "Lucas Ramos"
$Email   = "bezerralucasvincios@gmail.com"

function Parar($mensagem) {
    Write-Host ""
    Write-Host "FALHOU: $mensagem" -ForegroundColor Red
    exit 1
}

Set-Location $PSScriptRoot

git rev-parse --verify HEAD *> $null
if ($LASTEXITCODE -ne 0) { Parar "nao ha repositorio git aqui -- rode publicar.ps1 primeiro" }

# --------------------------------------------------------- 1. commit pendente
Write-Host "`n[1/3] Alteracoes locais" -ForegroundColor Green

git config user.name  $Nome
git config user.email $Email

$Sujo = git status --porcelain
if ($Sujo) {
    git status --short
    git add -A
    git commit -q -m "feat(essencias-e-mimos): reforca a abertura da proposta" `
        -m "Saudacao nominal ao cliente, selo de proposta comercial na marca e um bloco que diz de saida o que o documento e e como esta dividido. A validade passa a mostrar a data limite em vez do prazo em dias."
    if ($LASTEXITCODE -ne 0) { Parar "nao consegui commitar" }
    Write-Host "Commitado."
} else {
    Write-Host "Nada alterado."
}

# ------------------------------------------------------------- 2. autoria
Write-Host "`n[2/3] Reescrevendo a autoria do historico" -ForegroundColor Green
Write-Host "de qualquer e-mail para $Email"

$env:FILTER_BRANCH_SQUELCH_WARNING = "1"
git filter-branch -f --env-filter @"
GIT_AUTHOR_NAME='$Nome'
GIT_AUTHOR_EMAIL='$Email'
GIT_COMMITTER_NAME='$Nome'
GIT_COMMITTER_EMAIL='$Email'
export GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
"@ -- --all
if ($LASTEXITCODE -ne 0) { Parar "git filter-branch falhou" }

Write-Host "`nHistorico depois da reescrita:" -ForegroundColor Green
git log --pretty=format:"%h  %an <%ae>%n    %s"
Write-Host ""

$Erradas = git log --format="%ae" | Where-Object { $_ -ne $Email }
if ($Erradas) { Parar "ainda ha commits com outro e-mail: $($Erradas -join ', ')" }

# ---------------------------------------------------------------- 3. push
Write-Host "`n[3/3] Force push" -ForegroundColor Green
git push --force origin main
if ($LASTEXITCODE -ne 0) { Parar "git push --force falhou" }

$Link = "https://$Usuario.github.io/$Repo/essencias-e-mimos/"

Write-Host "`n=======================================================" -ForegroundColor Green
Write-Host " Publicado. O Pages republica em cerca de 1 minuto:"
Write-Host ""
Write-Host "   $Link" -ForegroundColor Cyan
Write-Host ""
Write-Host " A senha esta em SENHAS.local.md (fora do versionamento)."
Write-Host "=======================================================`n" -ForegroundColor Green
Write-Host "Sobrou a pasta .git\refs\original do filter-branch." -ForegroundColor DarkGray
Write-Host "Pode apagar: Remove-Item -Recurse -Force .git\refs\original" -ForegroundColor DarkGray
