"""Tests for the Parquet export."""

import duckdb

from reporting.export_marts import export_marts


# Only reporting tables are exported, with their rows and values.
def test_export_writes_only_reporting_tables(tmp_path):
    database = tmp_path / "flights.duckdb"
    with duckdb.connect(str(database)) as connection:
        connection.sql("create table fct_flights as select 'LY-001' as flight_id, 12 as delay_minutes")
        connection.sql("create table dim_airline as select unnest(['LY', 'SK']) as airline_code")
        connection.sql("create table quarantined_flights as select 'H4-457' as flight_id")
        connection.sql("create table other as select 1 as id")

    assert export_marts(database, tmp_path / "marts") == {"dim_airline": 2, "fct_flights": 1, "quarantined_flights": 1}
    assert sorted(path.name for path in (tmp_path / "marts").iterdir()) == [
        "dim_airline.parquet",
        "fct_flights.parquet",
        "quarantined_flights.parquet",
    ]
    assert duckdb.read_parquet(str(tmp_path / "marts" / "fct_flights.parquet")).fetchall() == [("LY-001", 12)]
