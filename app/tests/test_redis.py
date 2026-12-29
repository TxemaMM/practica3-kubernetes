import pytest
import redis

import main

# En dev no hay Redis (CACHE_ENABLED=false): estos tests se saltan
pytestmark = pytest.mark.skipif(main.cache is None, reason="Redis desactivado en este entorno")


@pytest.fixture(autouse=True)
def clave_de_prueba(monkeypatch):
    """Usa una clave propia para no tocar la caché real de la aplicación."""
    monkeypatch.setattr(main, "TOP_KEY", "test:ranking:top5")
    main.invalidate_cache()
    yield
    main.invalidate_cache()


def test_redis_responde(client):
    assert client.get("/status").get_json()["cache"] == "up"


def test_la_segunda_lectura_sale_de_redis():
    rows_db, first, _ = main.get_top5()
    rows_cache, second, _ = main.get_top5()

    assert (first, second) == ("db", "cache")
    assert rows_db == rows_cache


def test_invalidar_la_cache_obliga_a_volver_a_la_bd():
    main.get_top5()
    main.invalidate_cache()

    assert main.get_top5()[1] == "db"


def test_sin_redis_la_app_sigue_funcionando(client, monkeypatch):
    monkeypatch.setattr(main, "cache", redis.Redis(host="127.0.0.1", port=1))

    response = client.get("/status")
    assert response.status_code == 200
    assert response.get_json()["status"] == "degraded"
    assert main.get_top5()[1] == "db"
