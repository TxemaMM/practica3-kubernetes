import pytest

import main


@pytest.fixture
def client():
    """Navegador de mentira de Flask: hace peticiones sin levantar un servidor."""
    return main.app.test_client()
