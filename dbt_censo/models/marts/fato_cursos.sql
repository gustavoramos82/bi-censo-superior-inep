select
    ano_censo,
    co_ies,
    co_curso,
    co_local_oferta,
    co_municipio_lo as co_municipio,
    tp_atributo_curso,
    qt_curso,
    qt_vaga_total,
    qt_inscrito_total,
    qt_ingresso_total,
    qt_matricula_total,
    qt_concluinte_total
from {{ ref('stg_cursos') }}
where co_ies is not null
  and co_curso is not null