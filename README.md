# Leaf Code — Propostas

Propostas comerciais da Leaf Code publicadas como páginas estáticas no GitHub Pages.
O repositório é público, mas o conteúdo de cada proposta é **cifrado**: o HTML
publicado não revela valores, prazos nem dados do cliente sem a senha — nem no
"ver código-fonte".

## Como funciona o acesso

Cada proposta tem uma senha, que a Leaf Code envia ao cliente por WhatsApp.

1. O texto da proposta é cifrado com **AES-256-GCM**.
2. A chave é derivada da senha com **PBKDF2-SHA256, 300.000 iterações**.
3. O que vai para o repositório é só o texto cifrado (salt + IV + ciphertext em base64).
4. O navegador do cliente decifra localmente, via **Web Crypto API**, quando a senha é digitada.

Não existe servidor, banco de dados nem sessão: a senha nunca sai do navegador do
cliente. Ela fica guardada no `sessionStorage` só até a aba ser fechada, para não
pedir de novo a cada recarregamento.

Isso não substitui autenticação de verdade — quem tem a senha tem acesso, e quem
tiver o arquivo pode tentar quebrá-la por força bruta. Para uma proposta comercial
com validade de poucas semanas, é proteção mais que suficiente. Para dados
sensíveis, use repositório privado.

## Regra número um

**Nada versionado pode conter uma senha, nem em exemplo de comando.** O
repositório é público e o histórico do git guarda tudo para sempre: uma senha
commitada por engano continua acessível mesmo depois de removida do arquivo. Os
exemplos deste README usam `SUA_SENHA` de propósito.

O mesmo vale para dado de cliente — nome, telefone, e-mail, valores. Isso existe
só dentro do arquivo cifrado e do `src/`, que não é versionado. Nem o README nem
os scripts citam cliente nenhum pelo nome.

## Estrutura

```
.
├── index.html                    página de entrada, sem dado de cliente nenhum
├── publicar.ps1                  cria o repo, faz o push e liga o Pages (uso único)
├── atualizar.ps1                 commita, corrige a autoria e publica
├── rotacionar.ps1                troca senha exposta e limpa o histórico
├── SENHAS.local.md               senhas das propostas — NÃO versionado
├── assets/
│   ├── leafcode-logo.webp        logo horizontal
│   └── leafcode-icone.webp       ícone da folha
├── <cliente>/
│   └── index.html                proposta publicada (cifrada)
├── src/                          fonte em texto claro — NÃO versionado
│   └── <cliente>.html
└── tools/
    ├── encrypt.py                empacota a fonte na página com senha
    └── gate.template.html        tela de acesso + rotina de decifragem
```

O texto claro de cada proposta vive em `src/`, que está no `.gitignore`. Só o
resultado cifrado é commitado. **Nunca versione `src/`** — é ele que contém os
valores, os prazos e o nome do cliente em aberto.

## Publicar ou atualizar uma proposta

Requisitos: Python 3.9+ e a biblioteca `cryptography`.

```bash
pip install cryptography
```

Edite (ou crie) a fonte em `src/<cliente>.html`. É o corpo da página — `<style>`
mais o markup, sem `<html>`, `<head>` ou `<body>`; a tela de acesso fornece o
documento. Depois gere a versão cifrada:

```bash
python tools/encrypt.py src/<cliente>.html "SUA_SENHA" \
  --out <cliente>/index.html \
  --titulo "Proposta <Cliente>" \
  --cliente "<Cliente>"
```

| Argumento   | Para que serve                                                |
|-------------|---------------------------------------------------------------|
| `entrada`   | HTML da proposta em texto claro                               |
| `senha`     | senha que o cliente vai digitar — anote em `SENHAS.local.md`  |
| `--out`     | caminho do arquivo publicado                                  |
| `--titulo`  | título da aba do navegador                                    |
| `--cliente` | nome exibido na tela de acesso                                |

O template da tela de acesso busca a logo em `../assets/leafcode-logo.webp`, ou
seja, espera que a proposta fique em uma pasta um nível abaixo da raiz.

Commite e publique:

```bash
git add <cliente>/index.html
git commit -m "feat(<cliente>): atualiza valores da proposta"
git push
```

O GitHub Pages republica em cerca de um minuto.

## Primeira publicação

O histórico deste repositório nasceu fora do Windows, então a configuração inicial
vem empacotada em `leafcode-propostas.bundle`, ao lado da pasta do projeto. Para
restaurar o histórico, criar o repositório no GitHub e ligar o Pages de uma vez:

```powershell
cd "D:\01 Projetos\leafcode-propostas"
.\publicar.ps1
```

Precisa do [GitHub CLI](https://cli.github.com/) autenticado (`gh auth login`).
Depois dessa primeira vez, o fluxo é o `git push` normal.

## Se uma senha vazar

Uma senha que chegou a ser commitada está no histórico público para sempre, e
removê-la do arquivo não basta. O procedimento é trocar a senha, recifrar a
página e limpar o histórico:

```powershell
.\rotacionar.ps1 -Antiga "a_senha_que_vazou"
```

O script commita a correção, apaga a string antiga de todos os commits, descarta
o backup que o `filter-branch` cria em `refs/original/`, confere que ela não
sobrou em lugar nenhum e faz force push. A senha vai por parâmetro justamente
para não ficar escrita dentro do script, que é versionado. Quem clonou o repositório
antes da limpeza continua com a cópia antiga — por isso o que realmente protege
é a troca da senha, não a limpeza do histórico.

## Senhas

Ficam em `SENHAS.local.md`, na raiz da pasta local. Esse arquivo está no
`.gitignore` e nunca sobe para o GitHub — confira com
`git check-ignore -v SENHAS.local.md` se tiver dúvida.

Ele só existe nesta máquina e não está em backup nenhum: mantenha uma cópia no
gerenciador de senhas, porque sem a senha a proposta publicada é ilegível até
para você.

## Convenções

Commits seguem [Conventional Commits](https://www.conventionalcommits.org/pt-br/v1.0.0/),
com o escopo no cliente ou na área do projeto:

```
feat(<cliente>): publica proposta com acesso por senha
fix(tools): corrige derivação da chave em navegador antigo
docs: documenta o fluxo de publicação
chore: atualiza dependências
```

---

Leaf Code — Desenvolvimento de sites e sistemas
