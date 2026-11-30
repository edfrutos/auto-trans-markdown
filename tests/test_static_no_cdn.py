"""La interfaz web no debe cargar recursos de terceros (privacidad y Mac App Store)."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INDEX = ROOT / "static" / "index.html"
URL_ATTR = re.compile(r'(?:src|href)\s*=\s*["\'](https?:)?//', re.IGNORECASE)


def test_index_sin_recursos_externos():
    html = INDEX.read_text(encoding="utf-8")
    externos = [m.group(0) for m in URL_ATTR.finditer(html)]
    assert externos == [], f"index.html carga recursos externos: {externos}"


def test_vendor_presente():
    vendor = ROOT / "static" / "vendor"
    for nombre in ("tailwind.css", "fonts.css", "marked.min.js", "purify.min.js", "diff-match-patch.js"):
        assert (vendor / nombre).is_file(), f"falta static/vendor/{nombre}"
    css = (vendor / "fonts.css").read_text(encoding="utf-8")
    assert "googleapis" not in css and "gstatic" not in css


def test_app_css_antes_que_tailwind():
    """Como con el CDN, Tailwind va después de app.css para que `hidden` y las demás
    utilidades prevalezcan sobre los componentes (.btn-primary, etc.)."""
    html = INDEX.read_text(encoding="utf-8")
    app = html.index("/static/css/app.css")
    tw = html.index("/static/vendor/tailwind.css")
    assert app < tw


def test_tailwind_modo_oscuro_por_clase():
    """El botón de tema pone la clase `dark` en <html>; las variantes `dark:` deben seguirla."""
    css = (ROOT / "static" / "vendor" / "tailwind.css").read_text(encoding="utf-8")
    assert ".dark " in css and "prefers-color-scheme:dark" not in css.replace(" ", "")
