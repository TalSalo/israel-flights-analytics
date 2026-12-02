-- One row per flight: its most recent state across all snapshots.
-- Codeshares are still separate rows here.
select * rename (snapshot_at as last_seen_at)
from {{ ref('stg_iaa__flights') }}
qualify row_number() over (partition by flight_id order by snapshot_at desc) = 1
