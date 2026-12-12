select
    co_curso,
    any_value(no_curso) as no_curso,
    any_value(co_cine_rotulo) as co_cine_rotulo,
    any_value(no_cine_rotulo) as no_cine_rotulo,
    any_value(co_cine_area_geral) as co_cine_area_geral,
    any_value(no_cine_area_geral) as no_cine_area_geral,
    any_value(no_cine_area_especifica) as no_cine_area_especifica,
    any_value(no_cine_area_detalhada) as no_cine_area_detalhada,
    any_value(tp_modalidade_ensino) as tp_modalidade_ensino,
    any_value(ds_modalidade_ensino) as ds_modalidade_ensino,
    any_value(tp_grau_academico) as tp_grau_academico,
    any_value(ds_grau_academico) as ds_grau_academico,
    any_value(tp_nivel_academico) as tp_nivel_academico,
    any_value(ds_nivel_academico) as ds_nivel_academico,
    any_value(in_gratuito) as in_gratuito,
    any_value(ds_situacao) as ds_situacao,
    max(nu_carga_horaria) as nu_carga_horaria
from {{ ref('stg_cursos') }}
where co_curso is not null
group by co_curso