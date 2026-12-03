-- One row per airline, with its newest name on the board. Includes airlines that only sell seats on other airlines' flights.
select
    airline_code,
    arg_max(airline_name, last_seen_at) as airline_name,
    airline_code in (select airline_code from {{ ref('int_flight_movements') }}) as operates_flights
from {{ ref('int_flights_latest') }}
group by airline_code
