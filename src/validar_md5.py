import hashlib
import re
from pathlib import Path

RAW_DIR = Path("data/raw")
md5_files = list(RAW_DIR.glob("md5*"))

if not md5_files:
    raise FileNotFoundError("Nenhum arquivo md5 encontrado em data/raw.")

esperados: dict[str, str] = {}
padrao = re.compile(r"^\s*([0-9a-fA-F]{32})\s+[* ]?(.+?)\s*$")

for linha in md5_files[0].read_text(encoding="utf-8", errors="ignore").splitlines():
    match = padrao.match(linha)
    if match:
        hash_md5, nome_arquivo = match.groups()
        esperados[Path(nome_arquivo.strip()).name] = hash_md5.lower()

falhas = 0
for nome, hash_esperado in esperados.items():
    arquivo = RAW_DIR / nome
    if not arquivo.exists():
        print(f"[AUSENTE] {nome}")
        falhas += 1
        continue

    h = hashlib.md5()
    with arquivo.open("rb") as f:
        for bloco in iter(lambda: f.read(1024 * 1024), b""):
            h.update(bloco)

    hash_atual = h.hexdigest().lower()
    if hash_atual == hash_esperado:
        print(f"[OK]      {nome}")
    else:
        print(f"[FALHA]   {nome} (esperado={hash_esperado}, atual={hash_atual})")
        falhas += 1

if falhas:
    raise SystemExit(f"Validação concluída com {falhas} problema(s).")
print("Todos os arquivos conferidos com sucesso.")