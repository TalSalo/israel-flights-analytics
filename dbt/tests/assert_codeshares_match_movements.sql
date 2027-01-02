-- fct_codeshares must have exactly the flight numbers merged into fct_flights, and no airline sells its own flight.
select 'row count' as problem
where (select count(*) from {{ ref('fct_codeshares') }}) <> (select sum(codeshare_count) from {{ ref('fct_flights') }})
union all
select codeshare_id
from {{ ref('fct_codeshares') }}
where seller_airline_code = operating_airline_code
