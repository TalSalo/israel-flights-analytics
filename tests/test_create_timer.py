"""Tests for the online timer."""

import json
from unittest.mock import Mock, patch

from automation.create_timer import build_job, create_timer


# The timer must start the workflow on main with a POST request, four times a day in Israel time.
def test_job_starts_the_snapshot_workflow():
    job = build_job("secret")

    assert job["url"].endswith("/israel-flights-analytics/actions/workflows/snapshot.yml/dispatches")
    assert job["requestMethod"] == 1
    assert json.loads(job["extendedData"]["body"]) == {"ref": "main"}
    assert job["extendedData"]["headers"]["Authorization"] == "Bearer secret"
    assert job["schedule"]["timezone"] == "Asia/Jerusalem"
    assert job["schedule"]["hours"] == [2, 8, 14, 20]


# The job is sent to cron-job.org with its own key, and the number of the new timer is returned.
def test_create_timer_returns_the_job_number():
    with patch("automation.create_timer.requests.put", return_value=Mock(json=lambda: {"jobId": 7})) as put:
        assert create_timer({"title": "test"}, "key") == 7

    assert put.call_args.kwargs["json"] == {"job": {"title": "test"}}
    assert put.call_args.kwargs["headers"] == {"Authorization": "Bearer key"}
