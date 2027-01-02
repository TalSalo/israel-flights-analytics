-- Flights set aside because their slot breaks a rule the model relies on: a data quirk it does not
-- handle yet. They are left out of fct_flights and fct_codeshares, so the rest can still be published,
-- and the test warn_quarantined_flights lists them. The whole slot is set aside, because it is not
-- clear which of its flights operates.
with movements as (
    select
        flight_id as operating_flight_id,
        airline_code as operating_airline_code,
        unnest(list_prepend(flight_id, coalesce(codeshare_flight_ids, []))) as flight_id
    from {{ ref('int_flight_movements') }}
),

-- Slots where an airline would sell a seat on its own flight.
self_sold as (
    select distinct movements.operating_flight_id
    from movements
    inner join {{ ref('int_flights_latest') }} as flights using (flight_id)
    where movements.flight_id <> movements.operating_flight_id
        and flights.airline_code = movements.operating_airline_code
)

select
    flights.flight_id,
    movements.operating_flight_id,
    'airline sells its own flight' as reason,
    flights.airline_code,
    flights.flight_number,
    flights.direction,
    flights.airport_code,
    flights.scheduled_at_local,
    flights.status
from movements
inner join self_sold using (operating_flight_id)
inner join {{ ref('int_flights_latest') }} as flights using (flight_id)
