with source as (
    select * from {{ source('bronze', 'bronze_ies') }}
),

cleaned as (
    select
        try_cast(nullif(trim(NU_ANO_CENSO), '') as integer) as ano_censo,
        try_cast(nullif(trim(CO_IES), '') as bigint) as co_ies,
        trim(NO_IES) as no_ies,
        nullif(trim(SG_IES), '') as sg_ies,

        try_cast(nullif(trim(CO_MANTENEDORA), '') as bigint) as co_mantenedora,
        trim(NO_MANTENEDORA) as no_mantenedora,
        case
            when nullif(trim(NU_CNPJ_MANTENEDORA), '') in (null, '.', '-') then null
            else lpad(regexp_replace(trim(NU_CNPJ_MANTENEDORA), '[^0-9]', '', 'g'), 14, '0')
        end as cnpj_mantenedora,

        try_cast(nullif(trim(TP_REDE), '') as integer) as tp_rede,
        case try_cast(nullif(trim(TP_REDE), '') as integer)
            when 1 then 'Pública'
            when 2 then 'Privada'
            else 'Não informado'
        end as ds_rede,

        try_cast(nullif(trim(TP_ORGANIZACAO_ACADEMICA), '') as integer) as tp_organizacao_academica,
        case try_cast(nullif(trim(TP_ORGANIZACAO_ACADEMICA), '') as integer)
            when 1 then 'Universidade'
            when 2 then 'Centro Universitário'
            when 3 then 'Faculdade'
            when 4 then 'Instituto Federal (IF)'
            when 5 then 'CEFET'
            else 'Não informado'
        end as ds_organizacao_academica,

        try_cast(nullif(trim(TP_CATEGORIA_ADMINISTRATIVA), '') as integer) as tp_categoria_administrativa,
        case try_cast(nullif(trim(TP_CATEGORIA_ADMINISTRATIVA), '') as integer)
            when 1 then 'Pública Federal'
            when 2 then 'Pública Estadual'
            when 3 then 'Pública Municipal'
            when 4 then 'Privada com fins lucrativos'
            when 5 then 'Privada sem fins lucrativos'
            when 7 then 'Especial'
            else 'Outros'
        end as ds_categoria_administrativa,

        try_cast(nullif(nullif(trim(CO_MUNICIPIO_IES), '.'), '') as integer) as co_municipio_ies,
        nullif(nullif(trim(NO_MUNICIPIO_IES), '.'), '') as no_municipio_ies,
        nullif(nullif(trim(SG_UF_IES), '.'), '') as sg_uf_ies,
        nullif(nullif(trim(NO_REGIAO_IES), '.'), '') as no_regiao_ies,
        try_cast(nullif(nullif(trim(IN_CAPITAL_IES), '.'), '') as integer) as in_capital_ies
    from source
)

select * from cleaned