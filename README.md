# Pipeline ELT & Analytics Engineering — Censo da Educação Superior 2025 (INEP)

Pipeline local de engenharia de dados, utilizando em arquitetura **Medallion** (`Raw` → `Bronze` → `Silver` → `Gold`) para validação de integridade, ingestão colunar, modelação dimensional (**Star Schema**) e análise executiva dos microdados oficiais do **Censo da Educação Superior 2025 (INEP)**.

---

## 1. Arquitetura e Fluxo de Dados

O pipeline foi projetado para processamento analítico local de alto desempenho e baixo consumo de memória (*out-of-core execution*), eliminando a necessidade de bancos OLTP intermediários ou infraestrutura em nuvem.

### Fluxo ponta a ponta
1. **Origem (`data/raw/*.csv` + `.md5`):** Microdados brutos do Censo da Educação Superior 2025 (INEP) e ficheiro oficial de *hashes* MD5.
2. **Validação Criptográfica (`src/validar_md5.py`):** Verifica os *hashes* MD5 dos ficheiros CSV brutos antes de qualquer leitura, garantindo integridade contra corrupção de download.
3. **Camada Bronze (`src/gerar_bronze.py` → `data/bronze/*.parquet`):** Conversão direta de CSVs brutos para **Apache Parquet** com compressão **Snappy** via **DuckDB**, utilizando `all_varchar=true` e `strict_mode=false` para preservar 100% da fidelidade dos dados originais (*schema-on-read*) e evitar falhas de *parsing* na borda.
4. **Camada Silver (`dbt_censo/models/silver/` → `main_silver`):** Materializada como *views* (`stg_ies`, `stg_cursos`) responsáveis por *casting* explícito de tipos (`INTEGER`, `BIGINT`, `VARCHAR`), normalização de chaves e decodificação de domínios categóricos do dicionário do INEP (rede administrativa, modalidade de ensino, grau académico, organização académica e classificação CINE).
5. **Camada Gold (`dbt_censo/models/gold/` → `main_gold`):** Materializada como tabelas analíticas em modelo **Star Schema** (`fato_cursos`, `dim_ies`, `dim_curso`, `dim_localidade`), acompanhada de **12 testes automatizados de qualidade e contrato de dados** (totalizando **18 etapas validadas** no `dbt build`).
6. **Exportação Analítica (`data/gold/*.parquet`):** Exporta as tabelas finais do catálogo DuckDB (`warehouse/`) para ficheiros Parquet individuais comprimidos em Snappy, prontos para consumo analítico.
7. **Camada Semântica & BI (`dashboard/censo_superior_2025.pbix`):** Conectado via Power Query (`Folder.Files` + `Parquet.Document`), com relacionamentos `1:*` unidirecionais e tabela dedicada `_Medidas` em DAX.

---

## 2. Stack Tecnológica

| Camada | Ferramenta / Biblioteca | Papel Técnico |
| :--- | :--- | :--- |
| **Linguagem & Ambiente** | Python 3.13 + `uv` | Gerenciamento determinístico de dependências (`pyproject.toml` / `uv.lock`) e orquestração CLI. |
| **Engine Analítica & Storage** | DuckDB + Apache Parquet | Execução vetorizada *in-process* e armazenamento colunar comprimido (Snappy). |
| **Transformação & Testes** | `dbt-core` + `dbt-duckdb` | Linhagem SQL modular, materialização Silver/Gold e *data quality gates*. |
| **Camada Semântica & BI** | Power BI Desktop + DAX | Conector via `Folder.Files` + `Parquet.Document`, relacionamentos `1:*` unidirecionais e medidas explícitas. |

---

## 3. Modelação Dimensional (Star Schema)

A camada Gold estrutura os microdados no grão de **Curso / Local de Oferta (`fato_cursos`)**, conectada a três dimensões conformadas com filtragem de direção única (`1:*`):

| Tabela | Papel | Chave Primária (PK) | Chaves Estrangeiras / Atributos Principais |
| :--- | :--- | :--- | :--- |
| **`fato_cursos`** | Tabela Fato | — | FKs: `co_ies`, `co_curso`, `co_municipio`, `co_local_oferta`. Métricas: `qt_vaga_total`, `qt_inscrito_total`, `qt_ingresso_total`, `qt_matricula_total`, `qt_concluinte_total`. |
| **`dim_ies`** | Dimensão | `co_ies` | `no_ies`, `ds_rede`, `ds_categoria_administrativa`, `ds_organizacao_academica`, `in_capital_ies`, `co_municipio_ies`. |
| **`dim_curso`** | Dimensão | `co_curso` | `no_cine_area_geral`, `no_cine_area_detalhada`, `co_cine_rotulo`, `ds_modalidade_ensino`, `ds_grau_academico`, `ds_nivel_academico`, `in_gratuito`. |
| **`dim_localidade`** | Dimensão | `co_municipio` | `no_municipio`, `sg_uf`, `no_uf`, `no_regiao`, `ds_capital_interior`, `in_capital`. |

### Governança e Testes Automatizados (`dbt test`)
* **Unicidade e Não-Nulidade (`unique` / `not_null`):** Garantidas nas chaves primárias de `dim_ies` (2.550 registros), `dim_curso` (46.124 registros) e `dim_localidade`, bem como nas chaves estrangeiras da `fato_cursos`.
* **Integridade Referencial (`relationships`):** Validação estrita de cobertura entre `fato_cursos` e as três dimensões (`co_ies`, `co_curso`, `co_municipio`), eliminando chaves órfãs antes da exposição ao BI.

---

## 4. Camada Semântica (DAX) e Visualização

No Power BI Desktop, os dados são consumidos diretamente de `data/gold/*.parquet` via Power Query (`Parquet.Document`), mantendo uma tabela dedicada de métricas explícitas (`_Medidas`) para evitar agregações implícitas incorretas sobre taxas e razões:

* **Totais e Contagens:** `Total Matrículas`, `Total Vagas`, `Total Inscritos`, `Total Ingressantes`, `Total Concluintes`, `Qtd IES Ativas`, `Qtd Cursos Ofertados`.
* **Taxas e Razões:**
  * `Candidato por Vaga`: `DIVIDE([Total Inscritos], [Total Vagas], 0)`
  * `Taxa Ocupação Vagas`: `DIVIDE([Total Ingressantes], [Total Vagas], 0)`
  * `Taxa Conclusão Aparente`: `DIVIDE([Total Concluintes], [Total Ingressantes], 0)`

### Principais Resultados Consolidados (Censo 2025)
* **Volume de Oferta vs. Demanda:** `25,90 Mi` de vagas ofertadas contra `10,64 Mi` de matrículas ativas e `5,18 Mi` de ingressantes (`19,99%` de taxa de ocupação global e `0,66` candidato por vaga).
* **Assimetria por Rede e Modalidade:** Forte concentração da oferta ociosa na rede privada e na modalidade EAD, enquanto cursos presenciais e instituições públicas apresentam maior relação candidato/vaga.
* **Estrutura Institucional:** `2.550` IES ativas ofertando `46.124` cursos, com predominância de matrículas concentradas em Universidades e Centros Universitários, e destaque para as áreas CINE de *Negócios, administração e direito*, *Saúde e bem-estar* e *Educação*.

### Visão do Dashboard
* **Aba 1 — Panorama Geral:** KPIs macro, comparativo Oferta vs. Matrículas por Rede, distribuição por Área Geral (CINE), ociosidade por Modalidade de Ensino e detalhamento estadual por UF.
* **Aba 2 — Instituições e Cursos:** KPIs de oferta e conclusão (`1,34 Mi` concluintes; `25,93%` de taxa de conclusão aparente), distribuição por Organização Acadêmica, ranking de cursos específicos (CINE detalhada), proporção Pública vs. Privada por Grau Acadêmico e tabela pesquisável de IES.

![Panorama Geral](docs/dashboard_panorama.png)
![Instituições e Cursos](docs/dashboard_instituicoes.png)

---

## 5. Estrutura do Repositório

* `dashboard/censo_superior_2025.pbix`: Relatório Power BI Desktop (Star Schema + DAX).
* `data/raw/`: Microdados CSV brutos e hashes MD5 (*gitignored*).
* `data/bronze/`: Camada Parquet bruta tipada como VARCHAR (*gitignored*).
* `data/gold/`: Dimensões e Fato em Parquet para consumo analítico (*gitignored*).
* `dbt_censo/models/silver/`: *Views* de limpeza, tipagem e decodificação (`stg_*`).
* `dbt_censo/models/gold/`: Modelos dimensionais (`dim_*`, `fato_cursos`) e `schema.yml`.
* `dbt_censo/dbt_project.yml`: Configuração do projeto e materializações do `dbt`.
* `docs/`: Capturas de tela e documentação visual.
* `src/validar_md5.py`: Verificação de *checksum* MD5 dos ficheiros brutos.
* `src/gerar_bronze.py`: Conversão CSV → Parquet via DuckDB.
* `src/main.py`: Orquestrador CLI completo com telemetria de tempo.
* `warehouse/`: Catálogo DuckDB local (*gitignored*).
* `pyproject.toml`, `uv.lock`, `.gitignore`, `README.md`: Gestão de ambiente, controlo de versão e documentação.

---

## 6. Como Reproduzir o Pipeline

### Pré-requisitos
* Python `>= 3.13`
* Gerenciador de pacotes [`uv`](https://docs.astral.sh/uv/)
* Power BI Desktop (para abrir e atualizar o `.pbix`)

### Passo a passo
1. **Clonar o repositório e instalar as dependências:**
   ```bash
   git clone [https://github.com/gustavoramos82/bi-censo-superior-inep.git](https://github.com/gustavoramos82/bi-censo-superior-inep.git)
   cd bi-censo-superior-inep
   uv sync