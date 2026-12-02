-- Every flight must be an operating flight or a codeshare of one: none lost, none counted twice.
with movements as (
    select count(*) + sum(codeshare_count) as flights
    from {{ ref('int_flight_movements') }}
),

latest as (
    select count(*) as flights
    from {{ ref('int_flights_latest') }}
)

select movements.flights as movement_flights, latest.flights as latest_flights
from movements
cross join latest
where movements.flights <> latest.flights
