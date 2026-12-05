-- One row per terminal at Ben Gurion that has flights. Filters flights and codeshares together.
select distinct
    terminal,
    'Terminal ' || terminal as terminal_name
from {{ ref('fct_flights') }}
