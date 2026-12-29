import main


def test_health_responde_ok(client):
    response = client.get("/health")

    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}


def test_con_la_bd_caida_sigue_viva_pero_no_lista(client, monkeypatch):
    # Puerto 1: ahí no escucha nadie, así que la conexión falla de verdad
    monkeypatch.setitem(main.DB_CONFIG, "host", "127.0.0.1")
    monkeypatch.setitem(main.DB_CONFIG, "port", 1)

    assert client.get("/health").status_code == 200

    response = client.get("/status")
    assert response.status_code == 503
    assert response.get_json()["database"] == "down"
