-- Lists the flights left out of the marts. A warning, so the rest is still published.
{{ config(severity='warn') }}
select flight_id, reason
from {{ ref('quarantined_flights') }}
