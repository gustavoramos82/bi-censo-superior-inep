select
    co_municipio_lo as co_municipio,
    any_value(no_municipio_lo) as no_municipio,
    any_value(sg_uf_lo) as sg_uf,
    any_value(no_uf_lo) as no_uf,
    any_value(no_regiao_lo) as no_regiao,
    max(in_capital_lo) as in_capital,
    case max(in_capital_lo)
        when 1 then 'Capital'
        when 0 then 'Interior'
        else 'Exterior / Não aplicável'
    end as ds_capital_interior
from {{ ref('stg_cursos') }}
group by co_municipio_lo