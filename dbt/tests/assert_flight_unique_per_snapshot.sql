-- A flight must appear only once in each snapshot.
select snapshot_at, flight_id
from {{ ref('stg_iaa__flights') }}
group by all
having count(*) > 1
