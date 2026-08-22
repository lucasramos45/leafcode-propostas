# rotacionar.ps1 -- remove uma senha exposta do historico e publica a nova versao.
#
#     cd "D:\01 Projetos\leafcode-propostas"
#     .\rotacionar.ps1 -Antiga "senha_que_vazou"
#
# A senha vem por parametro de proposito: assim ela nao fica escrita neste
# arquivo, que e versionado.
#
# O script:
#   1. commita os arquivos ja corrigidos
#   2. apaga a string da senha antiga de TODOS os commits
#   3. descarta o backup que o filter-branch cria e limpa os objetos soltos
#   4. confere que a senha nao existe mais em nenhum commit nem em nenhum arquivo
#   5. force push
#
# Isso nao desfaz o vazamento: quem clonou o repositorio no intervalo tem a senha
# antiga e o arquivo cifrado daquela versao. O que protege de verdade e ter
# trocado a senha -- a pagina publicada usa outra chave, e a antiga nao abre nada.

param(
    [Parameter(Mandatory = $true)]
    [string]$Antiga
)

$ErrorActionPreference = "Continue"

function Parar($mensagem) {
    Write-Host ""
    Write-Host "FALHOU: $mensagem" -ForegroundColor Red
    exit 1
}

Set-Location $PSScriptRoot

git rev-parse --verify HEAD *> $null
if ($LASTEXITCODE -ne 0) { Parar "nao ha repositorio git aqui" }

# ------------------------------------------------------------- 1. commit
Write-Host "`n[1/5] Commitando a correcao" -ForegroundColor Green
git status --short
git add -A

$Staged = git diff --cached --name-only
if ($Staged) {
    git commit -q -m "fix: remove a senha da proposta dos arquivos versionados" `
        -m "A senha aparecia no exemplo de uso do README e na mensagem final dos scripts de publicacao. Os exemplos passam a usar placeholder, o README deixa de citar cliente pelo nome, e a senha real vive so em SENHAS.local.md, que esta no .gitignore. A senha exposta foi revogada e a pagina publicada foi cifrada de novo com outra chave."
    if ($LASTEXITCODE -ne 0) { Parar "nao consegui commitar" }
} else {
    Write-Host "Nada para commitar."
}

# ---------------------------------------------------- 2. limpar o historico
Write-Host "`n[2/5] Apagando a senha antiga de todo o historico" -ForegroundColor Green

$env:FILTER_BRANCH_SQUELCH_WARNING = "1"
$Filtro = "grep -rlZ '$Antiga' . 2>/dev/null | xargs -0 -r sed -i 's/$Antiga/SUA_SENHA/g' ; true"
git filter-branch -f --tree-filter $Filtro -- --all
if ($LASTEXITCODE -ne 0) { Parar "git filter-branch falhou" }

# ------------------------------------------- 3. descartar o backup do filter
Write-Host "`n[3/5] Descartando o backup do filter-branch" -ForegroundColor Green

# O filter-branch guarda os commits ORIGINAIS em refs/original/. Enquanto essa
# ref existir, os commits antigos -- com a senha -- continuam no repositorio e
# seriam encontrados por qualquer busca em 'git rev-list --all'.
if (Test-Path ".git\refs\original") {
    Remove-Item -Recurse -Force ".git\refs\original"
}
git for-each-ref --format="%(refname)" refs/original | ForEach-Object {
    git update-ref -d $_
}
git reflog expire --expire=now --all
git gc --prune=now --quiet
Write-Host "Backup descartado e objetos soltos removidos."

# ------------------------------------------------------------ 4. conferir
Write-Host "`n[4/5] Conferindo" -ForegroundColor Green

$Commits = git rev-list --branches --remotes
if (-not $Commits) { Parar "nao consegui listar os commits" }

git grep -I -l $Antiga -- $Commits *> $null
$AchouNoHistorico = ($LASTEXITCODE -eq 0)
if ($AchouNoHistorico) {
    git grep -I -l $Antiga -- $Commits
    Parar "a senha antiga ainda aparece em algum commit"
}
Write-Host "Historico limpo: a senha nao esta em nenhum commit." -ForegroundColor Green

$Arquivos = Get-ChildItem -Recurse -File |
    Where-Object {
        $_.FullName -notmatch '\\\.git\\' -and
        $_.Name -ne 'SENHAS.local.md'
    }
$NoDisco = $Arquivos | Select-String -Pattern ([regex]::Escape($Antiga)) -List -ErrorAction SilentlyContinue
if ($NoDisco) {
    $NoDisco | ForEach-Object { Write-Host $_.Path -ForegroundColor Red }
    Parar "a senha antiga ainda esta em arquivo na pasta"
}
Write-Host "Pasta limpa: nenhum arquivo versionado contem a senha." -ForegroundColor Green

# ---------------------------------------------------------------- 5. push
Write-Host "`n[5/5] Force push" -ForegroundColor Green
git push --force origin main
if ($LASTEXITCODE -ne 0) { Parar "git push --force falhou" }

Write-Host "`n=======================================================" -ForegroundColor Green
Write-Host " Publicado. A nova senha esta em SENHAS.local.md."
Write-Host ""
Write-Host " Se voce ja mandou a senha antiga para o cliente," -ForegroundColor Yellow
Write-Host " mande a nova: a antiga nao abre mais a pagina." -ForegroundColor Yellow
Write-Host "=======================================================`n" -ForegroundColor Green
Write-Host "No GitHub, confira em Insights > Forks se alguem copiou o" -ForegroundColor DarkGray
Write-Host "repositorio antes da limpeza." -ForegroundColor DarkGray
