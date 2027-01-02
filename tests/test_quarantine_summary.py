"""Tests for the quarantine summary."""

import duckdb

from reporting.quarantine_summary import quarantine_summary


# Quarantined flights are listed as a Markdown table.
def test_summary_lists_quarantined_flights(tmp_path):
    database = tmp_path / "flights.duckdb"
    with duckdb.connect(str(database)) as connection:
        connection.sql(
            "create table quarantined_flights as"
            " select 'H4-457' as flight_id, 'airline sells its own flight' as reason, 'CANCELED' as status"
        )

    assert quarantine_summary(database).splitlines() == [
        "1 flights quarantined: left out of the published tables.",
        "",
        "| flight_id | reason | status |",
        "| --- | --- | --- |",
        "| H4-457 | airline sells its own flight | CANCELED |",
    ]


# An empty quarantine says so.
def test_summary_without_quarantined_flights(tmp_path):
    database = tmp_path / "flights.duckdb"
    with duckdb.connect(str(database)) as connection:
        connection.sql("create table quarantined_flights (flight_id varchar, reason varchar, status varchar)")

    assert quarantine_summary(database) == "No flights quarantined."
