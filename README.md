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
com validade de 15 dias, é proteção mais que suficiente. Para dados sensíveis, use
repositório privado.

## Estrutura

```
.
├── index.html                    página de entrada, sem dado de cliente nenhum
├── publicar.ps1                  cria o repo, faz o push e liga o Pages (uso único)
├── assets/
│   ├── leafcode-logo.webp        logo horizontal
│   └── leafcode-icone.webp       ícone da folha
├── essencias-e-mimos/
│   └── index.html                proposta publicada (cifrada)
├── src/                          fonte em texto claro — NÃO versionado
│   └── essencias-e-mimos.html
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
python tools/encrypt.py src/essencias-e-mimos.html "SUA_SENHA" \
  --out essencias-e-mimos/index.html \
  --titulo "Proposta Essencias e Mimos" \
  --cliente "Essências e Mimos"
```

| Argumento   | Para que serve                                              |
|-------------|-------------------------------------------------------------|
| `entrada`   | HTML da proposta em texto claro                             |
| `senha`     | senha que o cliente vai digitar                             |
| `--out`     | caminho do arquivo publicado                                |
| `--titulo`  | título da aba do navegador                                  |
| `--cliente` | nome exibido na tela de acesso                              |

O template da tela de acesso busca a logo em `../assets/leafcode-logo.webp`, ou
seja, espera que a proposta fique em uma pasta um nível abaixo da raiz.

Commite e publique:

```bash
git add essencias-e-mimos/index.html
git commit -m "feat(essencias-e-mimos): atualiza valores da etapa Catálogo"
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

## Propostas ativas

| Cliente             | Link                                    | Validade   |
|---------------------|-----------------------------------------|------------|
| Essências e Mimos   | `/essencias-e-mimos/`                   | 05/09/2026 |

As senhas não ficam neste repositório. Guarde-as no seu gerenciador de senhas.

## Convenções

Commits seguem [Conventional Commits](https://www.conventionalcommits.org/pt-br/v1.0.0/),
com o escopo no cliente ou na área do projeto:

```
feat(essencias-e-mimos): publica proposta com acesso por senha
fix(tools): corrige derivação da chave em navegador antigo
docs: documenta o fluxo de publicação
chore: atualiza dependências
```

---

Leaf Code — Desenvolvimento de sites e sistemas
