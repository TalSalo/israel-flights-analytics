"""Create an online timer at cron-job.org that starts the Snapshot workflow on GitHub four times a day.

Run it once. The timer then works online, without this computer. It needs two secrets, each in its own text file
in the .flights-timer folder of the user's home directory, outside the repo:
- github_token.txt: fine-grained GitHub token for this repository only, with the permission "Actions: Read and write"
- cronjob_key.txt: API key from the settings of console.cron-job.org
"""

import json
from pathlib import Path

import requests

SECRETS_DIR = Path.home() / ".flights-timer"
WORKFLOW_URL = (
    "https://api.github.com/repos/TalSalo/israel-flights-analytics/actions/workflows/snapshot.yml/dispatches"
)


# Describe the timer: which address to call, how, and when (Israel time).
def build_job(github_token: str) -> dict:
    return {
        "title": "Israel flights snapshot",
        "enabled": True,
        "url": WORKFLOW_URL,
        "requestMethod": 1,  # POST
        "schedule": {
            "timezone": "Asia/Jerusalem",
            "expiresAt": 0,
            "hours": [2, 8, 14, 20],
            "minutes": [5],
            "mdays": [-1],
            "months": [-1],
            "wdays": [-1],
        },
        # Email when it fails (for example when the token expires), works again, or is switched off.
        "notification": {"onFailure": True, "onSuccess": True, "onDisable": True},
        "extendedData": {
            "headers": {
                "Authorization": f"Bearer {github_token}",
                "Accept": "application/vnd.github+json",
                "Content-Type": "application/json",
            },
            "body": json.dumps({"ref": "main"}),
        },
    }


# Create the timer and return its number.
def create_timer(job: dict, cronjob_key: str) -> int:
    headers = {"Authorization": f"Bearer {cronjob_key}"}
    response = requests.put("https://api.cron-job.org/jobs", json={"job": job}, headers=headers, timeout=30)
    response.raise_for_status()
    return response.json()["jobId"]


# Read the two secrets and create the timer.
def main() -> None:
    github_token = (SECRETS_DIR / "github_token.txt").read_text(encoding="utf-8-sig").strip()
    cronjob_key = (SECRETS_DIR / "cronjob_key.txt").read_text(encoding="utf-8-sig").strip()
    print(f"Created timer {create_timer(build_job(github_token), cronjob_key)}")


if __name__ == "__main__":
    main()
