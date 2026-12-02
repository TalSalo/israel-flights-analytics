"""Save the current Israel Airports Authority flight board as a Parquet snapshot."""

from datetime import datetime, timezone
from pathlib import Path

import pyarrow as pa
import pyarrow.parquet as pq
import requests

API_URL = "https://data.gov.il/api/3/action/datastore_search"
RESOURCE_ID = "e83f763b-b7d7-479e-b172-ae981ddc6de5"
PAGE_LIMIT = 32000
RAW_DIR = Path(__file__).resolve().parents[1] / "data" / "raw"


# Download every record currently published on the flight board.
def fetch_records() -> list[dict]:
    params = {"resource_id": RESOURCE_ID, "limit": PAGE_LIMIT}
    response = requests.get(API_URL, params=params, timeout=60)
    response.raise_for_status()
    result = response.json()["result"]
    if len(result["records"]) != result["total"]:
        raise RuntimeError(f"Got {len(result['records'])} of {result['total']} records")
    return result["records"]


# Write records to a timestamped Parquet file, stamping each row with the snapshot time.
def save_snapshot(records: list[dict], snapshot_at: datetime, raw_dir: Path) -> Path:
    raw_dir.mkdir(parents=True, exist_ok=True)
    path = raw_dir / f"flights_{snapshot_at:%Y%m%dT%H%M%SZ}.parquet"
    rows = [{**record, "snapshot_at": snapshot_at} for record in records]
    pq.write_table(pa.Table.from_pylist(rows), path)
    return path


# Fetch the flight board and store it as a new snapshot.
def main() -> None:
    records = fetch_records()
    path = save_snapshot(records, datetime.now(timezone.utc), RAW_DIR)
    print(f"Saved {len(records)} records to {path}")


if __name__ == "__main__":
    main()
