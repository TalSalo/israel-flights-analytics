-- One row per day, from the month of the first snapshot to the end of 2027. Extend the end date for later flights.
-- The week starts on Sunday and the weekend is Friday and Saturday, as in Israel.
with days as (
    select unnest(range(timestamp '2026-12-01', timestamp '2028-01-01', interval 1 day))::date as date_day
)

select
    date_day,
    year(date_day) as year,
    month(date_day) as month_number,
    monthname(date_day) as month_name,
    dayofweek(date_day) + 1 as weekday_number,
    dayname(date_day) as weekday_name,
    weekday_number in (6, 7) as is_weekend
from days
