import main


def test_conexion_a_la_bd(client):
    response = client.get("/status")

    assert response.status_code == 200
    assert response.get_json()["database"] == "up"


def test_existen_las_tablas():
    with main.db() as cur:
        cur.execute("SELECT table_name FROM information_schema.tables "
                    "WHERE table_schema = 'public'")
        tables = {row[0] for row in cur.fetchall()}

    assert {"games", "users", "votes"} <= tables


def test_la_portada_lee_de_la_bd(client):
    response = client.get("/")

    assert response.status_code == 200
    assert "No se puede leer la base de datos" not in response.text
