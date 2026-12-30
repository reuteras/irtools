#!/usr/bin/env python3
# Started with https://github.com/montysecurity/InfraHunter but only use the
# code for urlscan.io.

import argparse
import configparser
import hashlib
import json
import sys
from pathlib import Path
from time import sleep

import requests

# pylint: disable=W0622
from rich import print
from rich.markup import escape

# New scans return 404 until the screenshot is ready.
MAX_SCREENSHOT_ATTEMPTS = 60
SCREENSHOT_RETRY_DELAY = 2


def read_configuration(config_file):
    """Read configuration file."""
    config = configparser.RawConfigParser()
    config.read(config_file)
    if not config.sections():
        print("Can't find configuration file.")
        sys.exit(1)
    return config


def get_one_image(checked_url, image_url, uuid):
    """Get one image from urlscan.io."""
    image_request = requests.get(image_url, timeout=10)
    status_code = image_request.status_code
    if status_code == 200:
        with open(f"images/{uuid}.png", "wb") as f:
            for block in image_request.iter_content(1024):
                if not block:
                    break
                f.write(block)
        with open(f"images/{uuid}.png", "rb") as f:
            data = f.read()
            sha256 = hashlib.sha256(data).hexdigest()
        # If not a blank page
        if sha256 != "8a8a7e22837dbbf5fae83d0a9306297166408cd8c72b3ec88668c4430310568b":
            print(f"RESULT {escape(checked_url)}: {image_url} and images/{uuid}.png")
        else:
            Path.unlink(f"images/{uuid}.png")
            print(f"[red]Blank image[/red] for {escape(checked_url)}. Image removed.")
    return status_code


def get_images(uuids):
    """Get images from urlscan.io. Return True if all were fetched."""
    success = True
    for uuid, checked_url in uuids.items():
        image_url = f"https://urlscan.io/screenshots/{uuid}.png"
        for attempt in range(MAX_SCREENSHOT_ATTEMPTS):
            if attempt:
                sleep(SCREENSHOT_RETRY_DELAY)
            try:
                status_code = get_one_image(checked_url, image_url, uuid)
            except requests.RequestException as error:
                status_code = type(error).__name__
            if status_code != 404:
                break
        if status_code != 200:
            print(
                f"[red]No screenshot[/red] for {escape(checked_url)} ({status_code}). "
                f"See https://urlscan.io/result/{uuid}/"
            )
            success = False
    return success


def urlscan_submission(url, urlscan_key, visibility):
    """Submit url to urlscan. Return an empty dict on failure."""
    headers = {"API-Key": urlscan_key, "Content-Type": "application/json"}
    data = {"url": url, "visibility": visibility}
    try:
        response = requests.post(
            "https://urlscan.io/api/v1/scan/",
            headers=headers,
            data=json.dumps(data),
            timeout=10,
        )
    except requests.RequestException as error:
        print(f"[red]URLSCAN: Failed to submit {escape(url)}: {type(error).__name__}[/red]")
        return {}
    if response.status_code == 200:
        print(f"[green]Submitted {escape(url)}[/green]")
    elif response.status_code == 429:
        print(
            f"[red]URLSCAN: We somehow exceeded an API limit checking url {escape(url)}.[/red]"
        )
        return {}
    else:
        print(
            f"[red]URLSCAN: API error {response.status_code} submitting {escape(url)}.[/red]"
        )
        return {}
    uuid = response.json()["uuid"]
    return {uuid: url}


def main():
    """Main function."""
    uuids = {}
    parser = argparse.ArgumentParser(description="Get images from URLScan")
    parser.add_argument(
        "urls", metavar="urls", type=str, nargs="+", help="urls to check"
    )
    parser.add_argument(
        "--visibility",
        choices=["public", "unlisted", "private"],
        default="unlisted",
        help="who can see the scan on urlscan.io (default: %(default)s)",
    )

    args = parser.parse_args()
    config = read_configuration("urlscan.conf")

    if not Path("images").is_dir():
        Path("images").mkdir()

    urls = args.urls
    urlscan_apikey = config.get("urlscan", "apikey")

    success = True
    for url in urls:
        urlscan_result = urlscan_submission(url, urlscan_apikey, args.visibility)
        if urlscan_result:
            uuids.update(urlscan_result)
        else:
            success = False

    if not get_images(uuids):
        success = False
    if not success:
        sys.exit(1)


if __name__ == "__main__":
    main()
