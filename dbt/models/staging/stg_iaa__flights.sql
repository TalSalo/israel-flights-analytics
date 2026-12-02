-- One row per flight per snapshot: source columns renamed, typed and cleaned.
-- Codeshares are still separate rows here.
select
    concat_ws('-', CHOPER, CHFLTN, CHAORD, strftime(CHSTOL::timestamp, '%Y%m%dT%H%M')) as flight_id,
    snapshot_at,
    CHOPER as airline_code,
    CHFLTN as flight_number,
    regexp_replace(CHOPERD, '\s+', ' ', 'g') as airline_name,
    case CHAORD when 'A' then 'arrival' when 'D' then 'departure' end as direction,
    CHSTOL::timestamp as scheduled_at_local,
    CHPTOL::timestamp as updated_at_local,
    CHLOC1 as airport_code,
    CHLOC1D as airport_name,
    CHLOC1T as city_name,
    CHLOC1TH as city_name_he,
    CHLOCCT as country_name,
    CHLOC1CH as country_name_he,
    CHTERM::integer as terminal,
    nullif(CHCINT, '') as check_in_counters,
    nullif(CHCKZN, '') as check_in_zone,
    CHRMINE as status
from {{ source('iaa', 'flights') }}
