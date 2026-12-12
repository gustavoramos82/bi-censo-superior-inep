with source as (
    select * from {{ source('bronze', 'bronze_curso') }}
),

cleaned as (
    select
        try_cast(nullif(trim(NU_ANO_CENSO), '') as integer) as ano_censo,
        try_cast(nullif(trim(CO_CURSO), '') as bigint) as co_curso,
        try_cast(nullif(trim(CO_IES), '') as bigint) as co_ies,
        try_cast(nullif(nullif(trim(CO_LOCAL_OFERTA), '.'), '') as bigint) as co_local_oferta,

        trim(NO_CURSO) as no_curso,
        nullif(nullif(trim(CO_CINE_ROTULO), '.'), '') as co_cine_rotulo,
        nullif(nullif(trim(NO_CINE_ROTULO), '.'), '') as no_cine_rotulo,
        nullif(nullif(trim(CO_CINE_AREA_GERAL), '.'), '') as co_cine_area_geral,
        coalesce(nullif(nullif(trim(NO_CINE_AREA_GERAL), '.'), ''), 'Não classificado') as no_cine_area_geral,
        nullif(nullif(trim(NO_CINE_AREA_ESPECIFICA), '.'), '') as no_cine_area_especifica,
        nullif(nullif(trim(NO_CINE_AREA_DETALHADA), '.'), '') as no_cine_area_detalhada,

        -- Modalidade / Formato de Oferta (Decreto 12.456/2025 inclui Semipresencial = 3)
        try_cast(nullif(nullif(trim(TP_MODALIDADE_ENSINO), '.'), '') as integer) as tp_modalidade_ensino,
        case try_cast(nullif(nullif(trim(TP_MODALIDADE_ENSINO), '.'), '') as integer)
            when 1 then 'Presencial'
            when 2 then 'EAD'
            when 3 then 'Semipresencial'
            else 'Não informado'
        end as ds_modalidade_ensino,

        -- Grau Acadêmico ('.' ocorre em ABI ou Sequencial)
        try_cast(nullif(nullif(trim(TP_GRAU_ACADEMICO), '.'), '') as integer) as tp_grau_academico,
        case try_cast(nullif(nullif(trim(TP_GRAU_ACADEMICO), '.'), '') as integer)
            when 1 then 'Bacharelado'
            when 2 then 'Licenciatura'
            when 3 then 'Tecnológico'
            else 'Não aplicável (ABI / Sequencial)'
        end as ds_grau_academico,

        try_cast(nullif(nullif(trim(TP_NIVEL_ACADEMICO), '.'), '') as integer) as tp_nivel_academico,
        case try_cast(nullif(nullif(trim(TP_NIVEL_ACADEMICO), '.'), '') as integer)
            when 1 then 'Graduação'
            when 2 then 'Sequencial'
            else 'Não informado'
        end as ds_nivel_academico,

        try_cast(nullif(nullif(trim(IN_GRATUITO), '.'), '') as integer) as in_gratuito,
        try_cast(nullif(nullif(trim(TP_SITUACAO), '.'), '') as integer) as tp_situacao,
        case try_cast(nullif(nullif(trim(TP_SITUACAO), '.'), '') as integer)
            when 1 then 'Em atividade'
            when 2 then 'Extinto'
            when 3 then 'Em extinção'
            else 'Não informado'
        end as ds_situacao,

        try_cast(nullif(nullif(trim(TP_ATRIBUTO_CURSO), '.'), '') as integer) as tp_atributo_curso,
        coalesce(try_cast(nullif(nullif(trim(NU_CARGA_HORARIA), '.'), '-') as integer), 0) as nu_carga_horaria,

        -- Localidade de Oferta ('.' ocorre quando oferta é no exterior / sem município)
        coalesce(try_cast(nullif(nullif(trim(CO_MUNICIPIO_LO), '.'), '') as integer), -1) as co_municipio_lo,
        coalesce(nullif(nullif(trim(NO_MUNICIPIO_LO), '.'), ''), 'Exterior / Não aplicável') as no_municipio_lo,
        coalesce(nullif(nullif(trim(SG_UF_LO), '.'), ''), 'EX') as sg_uf_lo,
        coalesce(nullif(nullif(trim(NO_UF_LO), '.'), ''), 'Exterior / Não aplicável') as no_uf_lo,
        coalesce(nullif(nullif(trim(NO_REGIAO_LO), '.'), ''), 'Exterior / Não aplicável') as no_regiao_lo,
        try_cast(nullif(nullif(trim(IN_CAPITAL_LO), '.'), '') as integer) as in_capital_lo,

        -- Métricas principais (limpando '.' e '-')
        coalesce(try_cast(nullif(nullif(trim(QT_CURSO), '.'), '-') as bigint), 0) as qt_curso,
        coalesce(try_cast(nullif(nullif(trim(QT_VAGA_TOTAL), '.'), '-') as bigint), 0) as qt_vaga_total,
        coalesce(try_cast(nullif(nullif(trim(QT_INSCRITO_TOTAL), '.'), '-') as bigint), 0) as qt_inscrito_total,
        coalesce(try_cast(nullif(nullif(trim(QT_INGRESSO_TOTAL), '.'), '-') as bigint), 0) as qt_ingresso_total,
        coalesce(try_cast(nullif(nullif(trim(QT_MATRICULA_TOTAL), '.'), '-') as bigint), 0) as qt_matricula_total,
        coalesce(try_cast(nullif(nullif(trim(QT_CONCLUINTE_TOTAL), '.'), '-') as bigint), 0) as qt_concluinte_total
    from source
)

select * from cleaned