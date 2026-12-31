"""
The phone app ships its own copy of the lessons and dreams (so it works
offline). This test fails if someone edits one copy and forgets the other.

Fix it by copying:  cp backend/app/content/*.json app/assets/content/
"""

import json

import pytest

from app import config

APP_CONTENT = config.REPO_ROOT / "app" / "assets" / "content"


@pytest.mark.parametrize("name", ["lessons.json", "dreams.json"])
def test_app_copy_matches_backend(name):
    app_copy = APP_CONTENT / name
    if not app_copy.exists():
        pytest.skip("app folder not present")
    backend = json.loads((config.CONTENT_DIR / name).read_text(encoding="utf-8"))
    assert json.loads(app_copy.read_text(encoding="utf-8")) == backend
