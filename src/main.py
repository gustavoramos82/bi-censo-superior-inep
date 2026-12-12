import argparse
import hashlib
import re
import subprocess
import sys
import time
from pathlib import Path
import duckdb

SRC_DIR = Path(__file__).resolve().parent
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from gerar_bronze import gerar_bronze

ROOT_DIR = SRC_DIR.parent
RAW_DIR = ROOT_DIR / "data" / "raw"
GOLD_DIR = ROOT_DIR / "data" / "gold"
DBT_DIR = ROOT_DIR / "dbt_censo"
WAREHOUSE_PATH = ROOT_DIR / "warehouse" / "censo_superior.duckdb"

TABELAS_GOLD = ["dim_ies", "dim_curso", "dim_localidade", "fato_cursos"]


def passo_1_validar_md5() -> None:
    print("\n=== [1/4] Validando integridade MD5 em data/raw ===")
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
            print(f"  [AUSENTE] {nome}")
            falhas += 1
            continue

        h = hashlib.md5()
        with arquivo.open("rb") as f:
            for bloco in iter(lambda: f.read(1024 * 1024), b""):
                h.update(bloco)

        hash_atual = h.hexdigest().lower()
        if hash_atual == hash_esperado:
            print(f"  [OK]      {nome}")
        else:
            print(f"  [FALHA]   {nome} (esperado={hash_esperado}, atual={hash_atual})")
            falhas += 1

    if falhas:
        raise RuntimeError(f"Validação MD5 falhou em {falhas} arquivo(s).")


def passo_2_gerar_bronze() -> None:
    print("\n=== [2/4] Gerando camada Bronze em data/bronze ===")
    gerar_bronze()


def passo_3_dbt_build() -> None:
    print("\n=== [3/4] Executando dbt build (Silver + Gold + Testes) ===")
    cmd = ["dbt", "build", "--profiles-dir", "."]
    resultado = subprocess.run(cmd, cwd=DBT_DIR, check=False)
    if resultado.returncode != 0:
        raise RuntimeError(f"dbt build falhou com código {resultado.returncode}.")


def passo_4_exportar_gold() -> None:
    print("\n=== [4/4] Exportando camada Gold para data/gold ===")
    if not WAREHOUSE_PATH.exists():
        raise FileNotFoundError(f"Banco DuckDB não encontrado em {WAREHOUSE_PATH}")

    GOLD_DIR.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(WAREHOUSE_PATH), read_only=True)

    try:
        for tabela in TABELAS_GOLD:
            out = GOLD_DIR / f"{tabela}.parquet"
            con.execute(
                f"COPY main_gold.{tabela} TO '{out.as_posix()}' (FORMAT PARQUET, COMPRESSION SNAPPY);"
            )
            qtd = con.execute(f"SELECT count(*) FROM main_gold.{tabela}").fetchone()[0]
            print(f"  [OK] data/gold/{tabela}.parquet ({qtd:,} linhas)")
    finally:
        con.close()


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Orquestrador do pipeline Censo Superior INEP.")
    parser.add_argument(
        "--skip-md5",
        action="store_true",
        help="Pula a verificação MD5 (útil para reprocessamentos mais rápidos).",
    )
    parser.add_argument(
        "--step",
        choices=["all", "md5", "bronze", "dbt", "gold"],
        default="all",
        help="Executa todo o pipeline (all) ou apenas uma etapa específica.",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    inicio_total = time.perf_counter()

    etapas = [
        ("md5", "MD5", passo_1_validar_md5, args.skip_md5),
        ("bronze", "Bronze", passo_2_gerar_bronze, False),
        ("dbt", "dbt build", passo_3_dbt_build, False),
        ("gold", "Export Gold", passo_4_exportar_gold, False),
    ]

    try:
        for chave, nome, funcao, pular in etapas:
            if args.step != "all" and args.step != chave:
                continue
            if args.step == "all" and pular:
                print(f"\n=== Pulando etapa: {nome} ===")
                continue

            t0 = time.perf_counter()
            funcao()
            print(f"  -> Etapa '{nome}' concluída em {time.perf_counter() - t0:.2f}s")

        print(f"\nPipeline finalizado com sucesso em {time.perf_counter() - inicio_total:.2f}s.")
        return 0
    except Exception as exc:
        print(f"\n[ERRO] Pipeline interrompido: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())