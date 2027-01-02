# Israel Flights Analytics

Flight board data from the [Israel Airports Authority](https://data.gov.il/he/datasets/airport_authority/flydata), ingested with Python, modelled with dbt on DuckDB.

```
data.gov.il API -> Python -> Parquet snapshots -> dbt + DuckDB -> Parquet tables -> Power BI
```

## About the data

- The source is a rolling window of about four days, refreshed every 15 minutes. It keeps no history, so a workflow commits a timestamped snapshot to `data/raw` four times a day. An online timer (cron-job.org) starts it, because GitHub skips many scheduled runs. GitHub's own schedule is the backup.
- One row is one flight number. Codeshares repeat the same physical flight under several airlines, so `int_flight_movements` merges them. The source does not name the operating airline; it is inferred from check-in counters, actual landing and departure times, a short list of confirmed flights (`dbt/seeds/`) and flight numbers. This is the scheduled operator: the source cannot show a plane rented from another airline.
- `fct_codeshares` keeps the flight numbers that airlines sell on other airlines' planes, so you can see how punctual the flights are that an airline sells but does not operate.
- Actual times are landing and take-off, not the gate. In `fct_flights`, arrivals count as delayed from 15 minutes and departures from 30, which allows an assumed 15 minutes of taxi time.
- Flight times are in Israel local time. `snapshot_at` is in UTC.
- Source quirks are quarantined, not published: a slot that breaks a rule the model relies on (for example an airline selling a seat on its own flight) is left out of the reporting tables and listed with its reason in `quarantined_flights` and on the run page. The rest is still published, and a test warns about the quarantine instead of stopping the run.
- A flight that leaves the board before its scheduled time was usually rescheduled, so it is left out. From 2 January 2027, during a disruption without rescheduling, it counts as cancelled instead (dbt variable `withdrawn_as_cancelled_from`).

## Report

Open `powerbi/flights.pbip` in a current Power BI Desktop and click Refresh. It needs no local data: after each new snapshot, GitHub Actions builds and tests the tables and publishes them on the `marts` branch, where the report reads them.

| Page | Shows |
| --- | --- |
| Overview | Flights per day, delays, cancellations, busiest airlines and countries |
| Punctuality | Delayed arrivals and departures by airline and country |
| Who sells and who flies | How often customers are delayed when an airline sells them a seat on a partner's plane |

Every page can be filtered by date and terminal. On the Punctuality page, hovering over a country shows its airports with 10 or more flights, so a handful of flights cannot swing a percentage. It shows where delays happen, not why: the source gives no delay reasons. Collection started on 2 December 2026, so there are still few flights per airline. The screenshots are from 5 December 2026.

![Overview page](docs/images/overview.png)

![Punctuality page](docs/images/punctuality.png)

![Who sells and who flies page](docs/images/who_sells_and_who_flies.png)

## Written analysis

[israel-flight-analytics.docx](israel-flight-analytics.docx) describes the findings in words: the busiest airline and country, how delays differ between arrivals and departures, which airlines, countries and airports are delayed most, possible causes (only guesses, because the source gives no delay reasons), and how punctual the flights are that airlines sell on partners' planes. The numbers are from 5 December 2026. It is still a work in progress.

## Run it

Requires Python 3.13. In PowerShell:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt

python -m ingestion.fetch_flights   # save a snapshot to data/raw
pytest                              # test the ingestion code

cd dbt
dbt build --profiles-dir .          # build and test the models in data/flights.duckdb
cd ..
python -m reporting.export_marts    # write the reporting tables to data/marts as Parquet
```

## How it was built

This project was built entirely with [Claude Code](https://claude.com/claude-code). Claude wrote the code, models, tests, report files and documentation. The author set the goals, made the decisions, chose the report design and checked the results in Power BI. The author writes the written analysis; Claude filled in its numbers from the reporting tables.

- Time: about 7 hours.
- Tokens: about 30 million recorded. About 97% of them are the conversation being read again from cache at each step, and about 200,000 were written by Claude. The logs of the first sessions were lost, so the real total is higher.

## Layout

| Path | Contents |
| --- | --- |
| `ingestion/` | Downloads the flight board |
| `dbt/` | dbt project: sources, models and data tests |
| `reporting/` | Exports the reporting tables to Parquet |
| `automation/` | Creates the online timer that starts the snapshots |
| `powerbi/` | Power BI project: data model and report pages as text files |
| `docs/images/` | Screenshots of the report |
| `israel-flight-analytics.docx` | Written analysis of the findings |
| `tests/` | Python tests and the sample snapshot used in CI |
| `data/raw/` | Parquet snapshots, one file per run |
| `.github/workflows/` | CI (pytest and `dbt build`), and the scheduled snapshot that also publishes the tables |
