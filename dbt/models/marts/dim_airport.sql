-- One row per airport at the other end of a flight, with its newest names on the board.
select
    airport_code,
    arg_max(airport_name, last_seen_at) as airport_name,
    arg_max(city_name, last_seen_at) as city_name,
    arg_max(city_name_he, last_seen_at) as city_name_he,
    arg_max(country_name, last_seen_at) as country_name,
    arg_max(country_name_he, last_seen_at) as country_name_he
from {{ ref('int_flight_movements') }}
group by airport_code
