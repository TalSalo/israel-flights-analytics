"""Tests for the flight snapshot ingestion."""

from datetime import datetime, timezone
from unittest.mock import Mock, patch

import pyarrow.parquet as pq
import pytest

from ingestion.fetch_flights import fetch_records, save_snapshot

SNAPSHOT_AT = datetime(2026, 12, 2, 19, 30, tzinfo=timezone.utc)


# Build a fake API response containing the given records and total.
def api_response(records: list[dict], total: int) -> Mock:
    return Mock(json=lambda: {"result": {"records": records, "total": total}})


# Flight numbers must stay text, otherwise "001" would become 1.
def test_snapshot_keeps_leading_zeros_and_adds_timestamp(tmp_path):
    path = save_snapshot([{"CHOPER": "LY", "CHFLTN": "001"}], SNAPSHOT_AT, tmp_path)

    assert path.name == "flights_20261202T193000Z.parquet"
    assert pq.read_table(path).to_pylist() == [
        {"CHOPER": "LY", "CHFLTN": "001", "snapshot_at": SNAPSHOT_AT}
    ]


# A complete response is returned as is.
def test_fetch_returns_all_records():
    with patch("ingestion.fetch_flights.requests.get", return_value=api_response([{"_id": 1}], 1)):
        assert fetch_records() == [{"_id": 1}]


# A truncated response must fail instead of silently losing flights.
def test_fetch_fails_on_truncated_response():
    with patch("ingestion.fetch_flights.requests.get", return_value=api_response([{"_id": 1}], 2)):
        with pytest.raises(RuntimeError, match="Got 1 of 2 records"):
            fetch_records()
