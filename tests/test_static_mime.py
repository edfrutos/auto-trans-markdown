"""Tipos MIME de /static cuando el sandbox no deja leer los archivos del sistema."""

from __future__ import annotations

import mimetypes

import pytest

from src.static_mime import init_mimetypes


@pytest.fixture
def mimetypes_limpio(monkeypatch, tmp_path):
    """Deja mimetypes sin inicializar y con un archivo de sistema ilegible."""
    bloqueado = tmp_path / "mime.types"
    bloqueado.write_text("text/x-prueba prueba\n", encoding="utf-8")
    monkeypatch.setattr(mimetypes, "knownfiles", [str(bloqueado)])
    monkeypatch.setattr(mimetypes, "inited", False)
    monkeypatch.setattr(mimetypes, "_db", None)

    def open_denegado(*args, **kwargs):
        raise PermissionError(1, "Operation not permitted", str(bloqueado))

    monkeypatch.setattr(mimetypes, "open", open_denegado, raising=False)
    yield
    monkeypatch.undo()
    mimetypes.inited = False
    mimetypes._db = None
    mimetypes.init()


def test_sin_init_falla_como_en_el_sandbox(mimetypes_limpio):
    with pytest.raises(PermissionError):
        mimetypes.guess_type("tailwind.css")


def test_init_mimetypes_sobrevive_al_sandbox(mimetypes_limpio):
    init_mimetypes()
    assert mimetypes.guess_type("tailwind.css")[0] == "text/css"
    assert mimetypes.guess_type("app.js")[0] in ("text/javascript", "application/javascript")
    assert mimetypes.guess_type("index.html")[0] == "text/html"
    assert mimetypes.guess_type("fuente.woff2")[0] == "font/woff2"
