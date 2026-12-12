select distinct
    co_ies,
    no_ies,
    coalesce(sg_ies, no_ies) as sg_ies,
    co_mantenedora,
    no_mantenedora,
    cnpj_mantenedora,
    tp_rede,
    ds_rede,
    tp_organizacao_academica,
    ds_organizacao_academica,
    tp_categoria_administrativa,
    ds_categoria_administrativa,
    co_municipio_ies,
    no_municipio_ies,
    sg_uf_ies,
    no_regiao_ies,
    in_capital_ies
from {{ ref('stg_ies') }}
where co_ies is not null