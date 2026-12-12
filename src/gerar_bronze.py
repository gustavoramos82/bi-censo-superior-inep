from pathlib import Path
import duckdb

ROOT_DIR = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT_DIR / "data" / "raw"
BRONZE_DIR = ROOT_DIR / "data" / "bronze"

ARQUIVOS_BRONZE = {
    "bronze_ies.parquet": RAW_DIR / "ces2025_microdados_tabela_ies.csv",
    "bronze_curso.parquet": RAW_DIR / "ces2025_microdados_tabela_curso.csv",
}


def gerar_bronze() -> dict[str, int]:
    BRONZE_DIR.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect()
    totais: dict[str, int] = {}

    try:
        for nome_saida, origem in ARQUIVOS_BRONZE.items():
            if not origem.exists():
                raise FileNotFoundError(f"Ficheiro de origem não encontrado: {origem}")

            destino = BRONZE_DIR / nome_saida
            con.execute(
                f"""
                COPY (
                    SELECT *
                    FROM read_csv(
                        '{origem.as_posix()}',
                        sep=';',
                        header=true,
                        all_varchar=true,
                        encoding='utf-8',
                        strict_mode=false
                    )
                )
                TO '{destino.as_posix()}' (FORMAT PARQUET, COMPRESSION SNAPPY);
                """
            )
            qtd = con.execute(
                f"SELECT count(*) FROM read_parquet('{destino.as_posix()}')"
            ).fetchone()[0]
            totais[nome_saida] = qtd
            print(f"  [OK] {nome_saida} ({qtd:,} linhas)")
    finally:
        con.close()

    return totais


if __name__ == "__main__":
    print("=== A gerar camada Bronze em data/bronze ===")
    gerar_bronze()