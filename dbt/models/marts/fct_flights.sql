-- One row per physical flight, for reporting. Codeshares are counted on the operating flight.
-- The actual time is landing or take-off, not the gate, so departure delays include taxi time.
-- A flight is delayed from 15 minutes. Departures get 15 more as an assumed taxi time.
-- Quarantined flights are left out (see quarantined_flights).
select
    flight_id,
    direction,
    airline_code,
    flight_number,
    airport_code,
    terminal,
    scheduled_at_local::date as scheduled_date,
    scheduled_at_local,
    case when status in ('LANDED', 'DEPARTED') then updated_at_local end as actual_at_local,
    date_diff('minute', scheduled_at_local, actual_at_local) as delay_minutes,
    delay_minutes >= case direction when 'arrival' then 15 when 'departure' then 30 end as is_delayed,
    status = 'CANCELED' as is_cancelled,
    status,
    codeshare_count,
    codeshare_flights,
    last_seen_at
from {{ ref('int_flight_movements') }}
where flight_id not in (select operating_flight_id from {{ ref('quarantined_flights') }})
