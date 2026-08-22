# rotacionar.ps1 -- remove uma senha exposta do historico e publica a nova versao.
#
#     cd "D:\01 Projetos\leafcode-propostas"
#     .\rotacionar.ps1
#
# A senha da primeira proposta foi commitada por engano no exemplo de uso do
# README e na mensagem final dos scripts de publicacao, e foi ao ar no
# repositorio publico. Este script:
#   1. commita os arquivos ja corrigidos (exemplos com placeholder)
#   2. apaga a string da senha antiga de TODOS os commits do historico
#   3. confere que ela nao existe mais em lugar nenhum
#   4. force push
#
# Isso nao desfaz o vazamento: quem clonou o repositorio no intervalo tem a senha
# antiga e o arquivo cifrado daquela versao. Por isso a senha foi trocada -- a
# pagina publicada agora usa outra chave, e a antiga nao abre mais nada.

$ErrorActionPreference = "Continue"

$Antiga = "SUA_SENHA"

function Parar($mensagem) {
    Write-Host ""
    Write-Host "FALHOU: $mensagem" -ForegroundColor Red
    exit 1
}

Set-Location $PSScriptRoot

git rev-parse --verify HEAD *> $null
if ($LASTEXITCODE -ne 0) { Parar "nao ha repositorio git aqui" }

# ------------------------------------------------------------- 1. commit
Write-Host "`n[1/4] Commitando a correcao" -ForegroundColor Green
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
Write-Host "`n[2/4] Apagando a senha antiga de todo o historico" -ForegroundColor Green
Write-Host "Reescreve todos os commits -- pode demorar um pouco."

$env:FILTER_BRANCH_SQUELCH_WARNING = "1"
$Filtro = "grep -rlZ '$Antiga' . 2>/dev/null | xargs -0 -r sed -i 's/$Antiga/SUA_SENHA/g' ; true"
git filter-branch -f --tree-filter $Filtro -- --all
if ($LASTEXITCODE -ne 0) { Parar "git filter-branch falhou" }

# ------------------------------------------------------------ 3. conferir
Write-Host "`n[3/4] Conferindo" -ForegroundColor Green

git grep -I -l $Antiga $(git rev-list --all) *> $null
if ($LASTEXITCODE -eq 0) { Parar "a senha antiga ainda aparece em algum commit" }
Write-Host "Historico limpo: a senha antiga nao esta em nenhum commit." -ForegroundColor Green

$Arquivos = Get-ChildItem -Recurse -File |
    Where-Object { $_.FullName -notmatch '\\\.git\\' -and $_.Name -ne 'SENHAS.local.md' -and $_.Name -ne 'rotacionar.ps1' }
$NoDisco = $Arquivos | Select-String -Pattern $Antiga -List -ErrorAction SilentlyContinue
if ($NoDisco) {
    $NoDisco | ForEach-Object { Write-Host $_.Path -ForegroundColor Red }
    Parar "a senha antiga ainda esta em arquivo na pasta"
}
Write-Host "Pasta limpa: nenhum arquivo versionado contem a senha." -ForegroundColor Green

# ---------------------------------------------------------------- 4. push
Write-Host "`n[4/4] Force push" -ForegroundColor Green
git push --force origin main
if ($LASTEXITCODE -ne 0) { Parar "git push --force falhou" }

Write-Host "`n=======================================================" -ForegroundColor Green
Write-Host " Publicado. A nova senha esta em SENHAS.local.md."
Write-Host ""
Write-Host " Se voce ja mandou a senha antiga para o cliente," -ForegroundColor Yellow
Write-Host " mande a nova: a antiga nao abre mais a pagina." -ForegroundColor Yellow
Write-Host "=======================================================`n" -ForegroundColor Green
Write-Host "Sobrou .git\refs\original do filter-branch. Pode apagar:" -ForegroundColor DarkGray
Write-Host "  Remove-Item -Recurse -Force .git\refs\original" -ForegroundColor DarkGray
Write-Host "No GitHub, confira em Insights > Forks se alguem copiou o repositorio" -ForegroundColor DarkGray
Write-Host "antes da limpeza." -ForegroundColor DarkGray
