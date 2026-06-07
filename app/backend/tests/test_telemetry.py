import importlib


def test_telemetry_disabled_by_default(monkeypatch) -> None:
    monkeypatch.delenv("APPLICATIONINSIGHTS_CONNECTION_STRING", raising=False)
    main = importlib.reload(importlib.import_module("app.main"))
    assert main.TELEMETRY_ENABLED is False


def test_app_still_serves_health_without_telemetry() -> None:
    from fastapi.testclient import TestClient
    from app.main import app

    response = TestClient(app).get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}
