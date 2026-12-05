-- One row per flight number that an airline sells on another airline's flight.
-- Delays and cancellations are those of the operating flight.
with sold as (
    select
        flight_id as operating_flight_id,
        unnest(codeshare_flight_ids) as flight_id
    from {{ ref('int_flight_movements') }}
)

select
    sold.flight_id as codeshare_id,
    sellers.airline_code as seller_airline_code,
    sellers.flight_number as seller_flight_number,
    sold.operating_flight_id,
    flights.airline_code as operating_airline_code,
    flights.direction,
    flights.airport_code,
    flights.terminal,
    flights.scheduled_date,
    flights.delay_minutes,
    flights.is_delayed,
    flights.is_cancelled
from sold
inner join {{ ref('int_flights_latest') }} as sellers using (flight_id)
inner join {{ ref('fct_flights') }} as flights on sold.operating_flight_id = flights.flight_id
