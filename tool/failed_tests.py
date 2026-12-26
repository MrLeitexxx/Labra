"""Names the tests that failed, where everyone can read it on GitHub.

    python tool/failed_tests.py <result of flutter test --file-reporter json:…>
"""

import json
import sys

names, errors = {}, {}
for line in open(sys.argv[1], encoding="utf-8"):
    event = json.loads(line)
    if not isinstance(event, dict):
        continue
    if event["type"] == "testStart":
        names[event["test"]["id"]] = event["test"]["name"]
    elif event["type"] == "error":
        errors.setdefault(event["testID"], []).append(event["error"])
    elif event["type"] == "print" and "EXCEPTION CAUGHT" in event["message"]:
        errors.setdefault(event["testID"], []).append(event["message"])
for test, texts in errors.items():
    # GitHub reads one line, with %0A for a new one.
    text = "\n".join(texts)[:3000]
    text = text.replace("%", "%25").replace("\r", "").replace("\n", "%0A")
    print(f"::error::{names.get(test, test)}%0A{text}")
