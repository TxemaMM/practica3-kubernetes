def test_las_peticiones_de_usuario_se_cuentan(client):
    client.get("/login")

    metrics = client.get("/metrics").text
    assert 'web_request_duration_seconds_count{method="GET",status="200",view="login"}' in metrics


def test_las_probes_no_se_cuentan(client):
    client.get("/health")

    assert 'view="health"' not in client.get("/metrics").text
