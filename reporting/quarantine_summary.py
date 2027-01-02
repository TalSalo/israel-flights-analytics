"""Print the quarantined flights as Markdown for the GitHub run summary."""

from pathlib import Path

import duckdb

DATA_DIR = Path(__file__).resolve().parents[1] / "data"
COLUMNS = ["flight_id", "reason", "status"]


# Return a Markdown table of the quarantined flights, or a line saying there are none.
def quarantine_summary(database: Path) -> str:
    with duckdb.connect(str(database), read_only=True) as connection:
        rows = connection.sql(f"select {', '.join(COLUMNS)} from quarantined_flights order by flight_id").fetchall()
    if not rows:
        return "No flights quarantined."
    lines = [
        f"{len(rows)} flights quarantined: left out of the published tables.",
        "",
        "| " + " | ".join(COLUMNS) + " |",
        "|" + " --- |" * len(COLUMNS),
    ]
    lines += ["| " + " | ".join(str(value) for value in row) + " |" for row in rows]
    return "\n".join(lines)


if __name__ == "__main__":
    print(quarantine_summary(DATA_DIR / "flights.duckdb"))
