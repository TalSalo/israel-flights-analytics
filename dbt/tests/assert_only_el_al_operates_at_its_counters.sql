-- int_flight_movements assumes that only El Al operates flights from check-in counters 78-99.
select flight_id, airline_name, check_in_counters
from {{ ref('int_flight_movements') }}
where check_in_counters = '78-99' and airline_code <> 'LY'
