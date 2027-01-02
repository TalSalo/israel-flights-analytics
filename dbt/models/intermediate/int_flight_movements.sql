-- One row per physical flight: codeshares are merged into the flight that operates them.
-- The source does not name the operating airline, so it is inferred.
-- Flights share a slot when they have the same scheduled time, direction, airport (the origin of
-- arrivals), terminal and check-in counters and, once landed or departed, the same actual time.
-- Different actual times mean different planes, and so do a cancelled flight and one that is not
-- cancelled: codeshares are cancelled with their plane. Within a slot:
--   1. Check-in counters: only El Al uses 78-99, so other airlines there are El Al codeshares.
--   2. Confirmed flights: numbers in the confirmed_operating_flights seed operate.
--   3. No counters yet (all arrivals, many future departures): a flight is an El Al codeshare
--      if its airline's number range (per thousand) has been seen at counters 78-99.
--      El Al codeshares join the lowest El Al number in the slot, which then operates: before
--      counters are known, an El Al plane and a partner's plane can share a slot.
--   4. Otherwise the lowest flight number operates, any other number below 1000 is a separate
--      flight, and the remaining numbers are codeshares of the lowest one.
-- The result is the scheduled operator. The source cannot show a plane rented from another airline.
with flights as (
    select
        *,
        coalesce(check_in_counters, 'none') as counter_group,
        case
            when status in ('LANDED', 'DEPARTED') then updated_at_local::varchar
            when status = 'CANCELED' then 'cancelled'
            else 'none'
        end as actual_time_group,
        -- Digits only, because a flight number can carry a letter (0328A) or start with an airline code (H7457).
        regexp_extract(flight_number, '^(?:[A-Z][A-Z0-9]|[0-9][A-Z])?([0-9]+)', 1)::integer as flight_digits,
        flight_digits // 1000 as number_range
    from {{ ref('int_flights_latest') }}
),

el_al_codeshare_ranges as (
    select distinct airline_code, number_range
    from flights
    where check_in_counters = '78-99' and airline_code <> 'LY'
),

flagged as (
    select
        flights.*,
        confirmed.airline_code is not null as is_confirmed,
        el_al_codeshare_ranges.airline_code is not null
        and (counter_group = '78-99' or (counter_group = 'none' and not is_confirmed)) as is_el_al_codeshare
    from flights
    left join el_al_codeshare_ranges using (airline_code, number_range)
    left join {{ ref('confirmed_operating_flights') }} as confirmed using (airline_code, flight_number)
),

ranked as (
    select
        *,
        row_number() over (
            partition by scheduled_at_local, direction, airport_code, terminal, counter_group, actual_time_group
            order by is_el_al_codeshare, is_confirmed desc, flight_digits, airline_code
        ) as slot_rank,
        -- The lowest El Al number in the slot, which operates the El Al codeshares.
        first_value(case when airline_code = 'LY' then flight_id end ignore nulls) over (
            partition by scheduled_at_local, direction, airport_code, terminal, counter_group, actual_time_group
            order by airline_code <> 'LY', flight_digits
            rows between unbounded preceding and unbounded following
        ) as el_al_flight_id,
        bool_or(is_el_al_codeshare) over (
            partition by scheduled_at_local, direction, airport_code, terminal, counter_group, actual_time_group
        ) as has_el_al_codeshares,
        first_value(flight_id) over (
            partition by scheduled_at_local, direction, airport_code, terminal, counter_group, actual_time_group
            order by is_el_al_codeshare, is_confirmed desc, flight_digits, airline_code
        ) as lowest_flight_id,
        slot_rank = 1
        or (not is_el_al_codeshare and (is_confirmed or flight_digits < 1000))
        or (has_el_al_codeshares and flight_id = el_al_flight_id) as is_operating,
        case
            when is_operating then flight_id
            when is_el_al_codeshare then coalesce(el_al_flight_id, lowest_flight_id)
            else lowest_flight_id
        end as operating_flight_id
    from flagged
),

codeshares as (
    select
        operating_flight_id as flight_id,
        count(*) as codeshare_count,
        string_agg(airline_code || flight_number, ', ' order by flight_digits, airline_code) as codeshare_flights,
        list(flight_id order by flight_digits, airline_code) as codeshare_flight_ids
    from ranked
    where not is_operating
    group by all
)

select
    ranked.* exclude (
        counter_group, actual_time_group, flight_digits, number_range, is_confirmed, is_el_al_codeshare,
        slot_rank, el_al_flight_id, has_el_al_codeshares, lowest_flight_id, is_operating, operating_flight_id
    ),
    coalesce(codeshares.codeshare_count, 0) as codeshare_count,
    codeshares.codeshare_flights,
    codeshares.codeshare_flight_ids
from ranked
left join codeshares using (flight_id)
where ranked.is_operating
