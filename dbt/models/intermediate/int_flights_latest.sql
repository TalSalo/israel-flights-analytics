-- One row per flight: its most recent state across all snapshots.
-- Codeshares are still separate rows here.
-- A flight missing from a snapshot taken before its scheduled time was rescheduled (it is on the board
-- again with a new time) or withdrawn, so it is left out.
with snapshots as (
    select
        snapshot_at,
        lead(snapshot_at) over (order by snapshot_at) as next_snapshot_at
    from (select distinct snapshot_at from {{ ref('stg_iaa__flights') }})
)

select flights.* rename (snapshot_at as last_seen_at)
from {{ ref('stg_iaa__flights') }} as flights
inner join snapshots using (snapshot_at)
qualify
    row_number() over (partition by flight_id order by snapshot_at desc) = 1
    and (
        next_snapshot_at is null
        or next_snapshot_at at time zone 'Asia/Jerusalem' >= scheduled_at_local
    )
