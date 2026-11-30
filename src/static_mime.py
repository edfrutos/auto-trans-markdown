"""Tabla de tipos MIME para los archivos estáticos, robusta frente al sandbox de macOS."""

from __future__ import annotations

import logging
import mimetypes

logger = logging.getLogger(__name__)

# Tipos que la tabla interna de Python 3.11 no trae y que sirve static/vendor.
_EXTRA_TYPES = {
    ".woff2": "font/woff2",
    ".woff": "font/woff",
    ".md": "text/markdown",
}


def init_mimetypes() -> None:
    """Inicializa ``mimetypes`` sin fallar si no se pueden leer los archivos del sistema.

    ``mimetypes.init()`` lee, entre otros, ``/etc/apache2/mime.types``. Dentro del
    App Sandbox (edición Mac App Store) ``os.path.isfile`` lo ve pero ``open`` da
    ``PermissionError``, y Starlette devolvía 500 en todo ``/static``. Si ocurre,
    se reinicia solo con la tabla interna de Python.
    """
    try:
        mimetypes.init()
    except OSError as e:
        logger.warning("Tipos MIME del sistema no legibles (%s); se usa la tabla interna", e)
        mimetypes.knownfiles = []
        mimetypes.inited = False
        mimetypes.init()
    for ext, mime in _EXTRA_TYPES.items():
        if not mimetypes.guess_type("x" + ext)[0]:
            mimetypes.add_type(mime, ext)
