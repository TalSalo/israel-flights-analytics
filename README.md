# Israel Flights Analytics

Flight board data from the [Israel Airports Authority](https://data.gov.il/he/datasets/airport_authority/flydata), ingested with Python, modelled with dbt on DuckDB.

```
data.gov.il API -> Python -> Parquet snapshots -> dbt + DuckDB -> Power BI (planned)
```

## About the data

- The source is a rolling window of about four days, refreshed every 15 minutes. It keeps no history, so a scheduled workflow commits a timestamped snapshot to `data/raw` several times a day.
- One row is one flight number. Codeshares repeat the same physical flight under several airlines, so `int_flight_movements` merges them. The source does not name the operating airline; it is inferred from check-in counters, actual landing and departure times, a short list of confirmed flights (`dbt/seeds/`) and flight numbers. This is the scheduled operator: the source cannot show a plane rented from another airline.
- `fct_codeshares` keeps the flight numbers that airlines sell on other airlines' planes, so you can see how punctual the flights are that an airline sells but does not operate.
- Actual times are landing and take-off, not the gate. In `fct_flights`, arrivals count as delayed from 15 minutes and departures from 30, which allows an assumed 15 minutes of taxi time.
- Flight times are in Israel local time. `snapshot_at` is in UTC.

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
python -m reporting.export_marts    # write the reporting tables to data/marts as Parquet, for Power BI
```

## Layout

| Path | Contents |
| --- | --- |
| `ingestion/` | Downloads the flight board |
| `dbt/` | dbt project: sources, models and data tests |
| `reporting/` | Exports the reporting tables to Parquet |
| `tests/` | Python tests and the sample snapshot used in CI |
| `data/raw/` | Parquet snapshots, one file per run |
| `.github/workflows/` | CI (pytest and `dbt build`) and the scheduled snapshot |
