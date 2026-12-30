"""Tests for bin/parse_cs_bin.py, run as a script on serialized Java maps."""

import csv
import runpy
import shutil
import subprocess
import sys
from pathlib import Path
from types import SimpleNamespace

import javaobj
import pytest

SCRIPT = Path(__file__).parent.parent / "bin" / "parse_cs_bin.py"
DATA = Path(__file__).parent / "data"


@pytest.fixture(name="logs")
def fixture_logs(tmp_path, monkeypatch):
    """Work in a temporary directory with one complete log folder."""
    monkeypatch.chdir(tmp_path)
    folder = tmp_path / "logs" / "server"
    folder.mkdir(parents=True)
    for file in DATA.glob("*.bin"):
        shutil.copy(file, folder)
    return folder


def run(*args):
    """Run the script on the logs directory."""
    return subprocess.run(
        [sys.executable, SCRIPT, "logs", *args],
        capture_output=True,
        text=True,
        check=True,
    )


def read(name, folder="logs_server"):
    """Read one of the created CSV files."""
    with open(Path("export") / folder / name, newline="") as file:
        return list(csv.DictReader(file))


def test_usage_when_only_later_beacon_has_session(logs):
    run()
    assert read("c2usage.csv") == [
        {"bid": "1", "domains": "a.example", "opened": ""},
        {"bid": "2", "domains": "b.example", "opened": "1700000000000"},
    ]


def test_passwords_are_redacted_by_default(logs):
    run()
    assert read("credentials.csv")[0]["password"] == "***REDACTED***"


def test_show_passwords(logs):
    run("--show-passwords")
    assert read("credentials.csv")[0]["password"] == "example-value"


@pytest.mark.parametrize("missing", ["c2info", "sessions"])
def test_incomplete_folder_does_not_stop_the_others(logs, missing):
    incomplete = logs.parent / "incomplete"
    shutil.copytree(logs, incomplete)
    (incomplete / f"{missing}.bin").unlink()

    result = run()

    assert f"Skipping export/logs_incomplete: no {missing}.csv" in result.stdout
    assert not Path("export/logs_incomplete/c2usage.csv").exists()
    assert len(read("c2usage.csv")) == 2


def test_corrupt_file_is_reported(logs):
    (logs / "targets.bin").write_bytes(b"not a java stream")
    result = run()
    assert "Error processing file: logs/server/targets.bin" in result.stdout
    assert len(read("c2usage.csv")) == 2


def run_with(monkeypatch, data):
    """Run the script with this data in place of the decoded .bin files."""
    monkeypatch.setattr(javaobj, "loads", lambda _bytes: data)
    monkeypatch.setattr("sys.argv", ["parse_cs_bin.py", "logs"])
    runpy.run_path(str(SCRIPT), run_name="__main__")


def test_archives(logs, monkeypatch):
    """Archives are a list, with names and values in turn in each entry."""
    for file in logs.iterdir():
        file.unlink()
    (logs / "archives.bin").touch()
    first = ["", "type", "task", "when", "1", "data", "a,b"]
    second = ["", "type", "note", "when", "2", "bid", "7"]
    run_with(
        monkeypatch,
        [SimpleNamespace(annotations=first), SimpleNamespace(annotations=second)],
    )
    assert read("archives.csv") == [
        {"type": "task", "when": "1", "data": "a,b", "bid": ""},
        {"type": "note", "when": "2", "data": "", "bid": "7"},
    ]


def test_unknown_files_are_ignored(logs):
    (logs / "other.bin").write_bytes(b"x")
    result = run()
    assert "Error" not in result.stdout
    assert not Path("export/logs_server/other.csv").exists()
