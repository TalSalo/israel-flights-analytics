"""Export the reporting tables (fct_, dim_ and quarantined_flights) from DuckDB to Parquet files for Power BI."""

from pathlib import Path

import duckdb

DATA_DIR = Path(__file__).resolve().parents[1] / "data"


# Write each reporting table to its own Parquet file and return the number of rows per table.
def export_marts(database: Path, marts_dir: Path) -> dict[str, int]:
    marts_dir.mkdir(parents=True, exist_ok=True)
    rows = {}
    with duckdb.connect(str(database), read_only=True) as connection:
        tables = connection.sql(
            "select table_name from information_schema.tables"
            " where starts_with(table_name, 'fct_') or starts_with(table_name, 'dim_')"
            " or table_name = 'quarantined_flights' order by table_name"
        ).fetchall()
        for (table,) in tables:
            data = connection.table(table)
            data.write_parquet(str(marts_dir / f"{table}.parquet"))
            rows[table] = len(data)
    return rows


# Export the local database to data/marts.
def main() -> None:
    for table, rows in export_marts(DATA_DIR / "flights.duckdb", DATA_DIR / "marts").items():
        print(f"{table}: {rows} rows")


if __name__ == "__main__":
    main()
