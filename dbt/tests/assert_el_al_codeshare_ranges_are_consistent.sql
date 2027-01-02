-- int_flight_movements assumes that a number range seen at El Al's counters is never used at others.
select airline_code, regexp_extract(flight_number, '^(?:[A-Z][A-Z0-9]|[0-9][A-Z])?([0-9]+)', 1)::integer // 1000 as number_range
from {{ ref('int_flights_latest') }}
where airline_code <> 'LY'
group by all
having bool_or(check_in_counters = '78-99') and bool_or(check_in_counters <> '78-99')
