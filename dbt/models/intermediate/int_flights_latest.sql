-- One row per flight: its most recent state across all snapshots.
-- Codeshares are still separate rows here.
-- A flight missing from a snapshot taken before its scheduled time was rescheduled (it is on the board
-- again with a new time) or withdrawn, so it is left out. From the date in the variable
-- withdrawn_as_cancelled_from, such a flight counts as cancelled instead: during a disruption,
-- flights are removed from the board without being rescheduled.
with snapshots as (
    select
        snapshot_at,
        lead(snapshot_at) over (order by snapshot_at) as next_snapshot_at
    from (select distinct snapshot_at from {{ ref('stg_iaa__flights') }})
),

latest as (
    select
        flights.*,
        snapshots.next_snapshot_at at time zone 'Asia/Jerusalem' as next_snapshot_at_local,
        next_snapshot_at_local < flights.scheduled_at_local as is_withdrawn
    from {{ ref('stg_iaa__flights') }} as flights
    inner join snapshots using (snapshot_at)
    qualify row_number() over (partition by flight_id order by snapshot_at desc) = 1
)

select
    * exclude (next_snapshot_at_local, is_withdrawn)
    replace (case when is_withdrawn then 'CANCELED' else status end as status)
    rename (snapshot_at as last_seen_at)
from latest
where not coalesce(is_withdrawn, false)
    or next_snapshot_at_local >= '{{ var("withdrawn_as_cancelled_from") }}'::timestamp
