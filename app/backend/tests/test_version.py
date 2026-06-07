from fastapi.testclient import TestClient

from app.main import app
from app.version import get_version


client = TestClient(app)


def test_get_version_defaults_to_dev(monkeypatch) -> None:
    monkeypatch.delenv("BUILD_SHA", raising=False)

    assert get_version() == {"version": "dev", "commit": "dev"}

    response = client.get("/version")

    assert response.status_code == 200
    assert response.json() == {"version": "dev", "commit": "dev"}


def test_get_version_reads_build_sha(monkeypatch) -> None:
    monkeypatch.setenv("BUILD_SHA", "abc1234")

    assert get_version() == {"version": "abc1234", "commit": "abc1234"}

    response = client.get("/version")

    assert response.status_code == 200
    assert response.json() == {"version": "abc1234", "commit": "abc1234"}
