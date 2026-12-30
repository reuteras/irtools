"""Tests for urlscan/urlscan.py. Nothing is sent to urlscan.io."""

import json
from pathlib import Path
from types import SimpleNamespace

import pytest
import requests

import urlscan


class Response:
    """The parts of requests.Response that the script uses."""

    def __init__(self, status_code, uuid=None, content=b"image"):
        self.status_code = status_code
        self.uuid = uuid
        self.content = content

    def json(self):
        return {"uuid": self.uuid}

    def iter_content(self, _size):
        yield self.content


class FakeApi:
    """Answer requests from queues. Screenshots are 404 when the queue is empty."""

    def __init__(self):
        self.posts = []
        self.gets = []
        self.submitted = []
        self.get_count = 0

    @staticmethod
    def answer(response):
        if isinstance(response, Exception):
            raise response
        return response

    def post(self, _url, data, **_kwargs):
        self.submitted.append(json.loads(data))
        return self.answer(self.posts.pop(0))

    def get(self, _url, **_kwargs):
        self.get_count += 1
        return self.answer(self.gets.pop(0) if self.gets else Response(404))


@pytest.fixture(name="api")
def fixture_api(tmp_path, monkeypatch):
    """Replace the network and work in a temporary directory."""
    api = FakeApi()
    monkeypatch.chdir(tmp_path)
    Path("urlscan.conf").write_text("[urlscan]\napikey=test\n")
    monkeypatch.setattr(requests, "post", api.post)
    monkeypatch.setattr(requests, "get", api.get)
    monkeypatch.setattr(urlscan, "sleep", lambda _seconds: None)
    return api


def run(monkeypatch, *args):
    """Run main() and return the exit code."""
    monkeypatch.setattr("sys.argv", ["urlscan.py", *args])
    try:
        urlscan.main()
    except SystemExit as error:
        return error.code
    return 0


@pytest.mark.parametrize(
    ("args", "visibility"),
    [([], "unlisted"), (["--visibility", "private"], "private")],
)
def test_visibility(api, monkeypatch, args, visibility):
    api.posts = [Response(200, "u1")]
    api.gets = [Response(200)]
    assert run(monkeypatch, "http://a.example", *args) == 0
    assert api.submitted == [{"url": "http://a.example", "visibility": visibility}]


def test_waits_for_screenshot(api, monkeypatch):
    api.posts = [Response(200, "u1")]
    api.gets = [Response(404), Response(200)]
    assert run(monkeypatch, "http://a.example") == 0
    assert Path("images/u1.png").read_bytes() == b"image"


@pytest.mark.parametrize(
    "failure", [Response(400), Response(429), requests.ConnectionError()]
)
def test_failed_submission_does_not_stop_the_others(api, monkeypatch, failure):
    api.posts = [Response(200, "u1"), failure, Response(200, "u3")]
    api.gets = [Response(200), Response(200)]
    urls = ["http://a.example", "http://b.example", "http://c.example"]
    assert run(monkeypatch, *urls) == 1
    assert sorted(p.name for p in Path("images").iterdir()) == ["u1.png", "u3.png"]


def test_gives_up_on_missing_screenshot(api, monkeypatch):
    api.posts = [Response(200, "u1")]
    assert run(monkeypatch, "http://a.example") == 1
    assert api.get_count == urlscan.MAX_SCREENSHOT_ATTEMPTS


def test_help_works_without_configuration(tmp_path, monkeypatch, capsys):
    monkeypatch.chdir(tmp_path)
    assert run(monkeypatch, "--help") == 0
    assert "--visibility" in capsys.readouterr().out


def test_missing_configuration(tmp_path, monkeypatch):
    monkeypatch.chdir(tmp_path)
    assert run(monkeypatch, "http://a.example") == 1


def test_blank_screenshot_is_removed(api, monkeypatch, capsys):
    blank = "8a8a7e22837dbbf5fae83d0a9306297166408cd8c72b3ec88668c4430310568b"
    monkeypatch.setattr(
        urlscan.hashlib,
        "sha256",
        lambda data: SimpleNamespace(hexdigest=lambda: blank if data == b"b" else "0"),
    )
    api.posts = [Response(200, "u1"), Response(200, "u2")]
    api.gets = [Response(200, content=b"b"), Response(200)]
    assert run(monkeypatch, "http://a.example", "http://b.example") == 0
    assert [p.name for p in Path("images").iterdir()] == ["u2.png"]
    assert "Blank image for http://a.example" in capsys.readouterr().out


@pytest.mark.parametrize("failure", [Response(500), requests.ConnectionError()])
def test_failed_screenshot_does_not_stop_the_others(api, monkeypatch, failure):
    api.posts = [Response(200, "u1"), Response(200, "u2")]
    api.gets = [failure, Response(200)]
    assert run(monkeypatch, "http://a.example", "http://b.example") == 1
    assert [p.name for p in Path("images").iterdir()] == ["u2.png"]


@pytest.mark.parametrize("url", ["http://a.example/[/x]", "http://a.example/?a[b]=1"])
def test_brackets_in_urls(api, monkeypatch, capsys, url):
    api.posts = [Response(200, "u1")]
    api.gets = [Response(200)]
    assert run(monkeypatch, url) == 0
    output = capsys.readouterr().out
    assert f"Submitted {url}" in output
    assert f"RESULT {url}:" in output


@pytest.mark.parametrize("failure", [Response(400), Response(429), requests.Timeout()])
def test_brackets_in_failed_urls(api, monkeypatch, capsys, failure):
    url = "http://a.example/[/x]"
    api.posts = [failure]
    assert run(monkeypatch, url) == 1
    assert url in capsys.readouterr().out
    api.posts = [Response(200, "u1")]
    api.gets = [Response(500)]
    assert run(monkeypatch, url) == 1
    assert f"No screenshot for {url}" in capsys.readouterr().out
