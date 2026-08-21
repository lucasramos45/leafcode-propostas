#!/usr/bin/env python3
"""Empacota uma proposta em HTML dentro de uma pagina com acesso por senha.

O conteudo da proposta e cifrado com AES-256-GCM e so existe cifrado no
repositorio. A chave e derivada da senha com PBKDF2-SHA256 (300.000 iteracoes)
e a decifragem acontece no navegador do cliente, via Web Crypto API. Sem a
senha, o HTML publicado nao revela nada — nem no "ver codigo-fonte".

Uso:
    python tools/encrypt.py src/essencias-e-mimos.html "senha" \
        --out essencias-e-mimos/index.html \
        --titulo "Proposta Essencias e Mimos"

O arquivo de entrada e o corpo da proposta (style + markup), sem <html>,
<head> ou <body>.
"""

import argparse
import base64
import json
import os
import sys
from pathlib import Path

from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC

ITERATIONS = 300_000
TEMPLATE = Path(__file__).with_name("gate.template.html")


def derive(password: str, salt: bytes) -> bytes:
    return PBKDF2HMAC(
        algorithm=hashes.SHA256(),
        length=32,
        salt=salt,
        iterations=ITERATIONS,
    ).derive(password.encode("utf-8"))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("entrada", help="HTML da proposta (corpo, em texto claro)")
    ap.add_argument("senha", help="senha que o cliente vai digitar")
    ap.add_argument("--out", required=True, help="caminho do HTML publicado")
    ap.add_argument("--titulo", default="Proposta", help="titulo da pagina")
    ap.add_argument("--cliente", default="", help="nome exibido na tela de acesso")
    args = ap.parse_args()

    conteudo = Path(args.entrada).read_text(encoding="utf-8")

    salt = os.urandom(16)
    nonce = os.urandom(12)
    cifrado = AESGCM(derive(args.senha, salt)).encrypt(
        nonce, conteudo.encode("utf-8"), None
    )

    payload = json.dumps(
        {
            "v": 1,
            "kdf": {"name": "PBKDF2", "hash": "SHA-256", "iter": ITERATIONS},
            "salt": base64.b64encode(salt).decode(),
            "iv": base64.b64encode(nonce).decode(),
            "data": base64.b64encode(cifrado).decode(),
        },
        separators=(",", ":"),
    )

    pagina = (
        TEMPLATE.read_text(encoding="utf-8")
        .replace("__TITULO__", args.titulo)
        .replace("__CLIENTE__", args.cliente or args.titulo)
        .replace("__PAYLOAD__", payload)
    )

    destino = Path(args.out)
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_text(pagina, encoding="utf-8")

    print(f"{destino}  ({len(pagina) / 1024:.0f} KB)  senha: {args.senha}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
