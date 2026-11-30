#!/usr/bin/env bash
# build-web-vendor.sh — genera static/vendor/ para que la interfaz web no cargue
# nada de terceros (cdn.tailwindcss.com, Google Fonts, jsDelivr).
#
# Solo hace falta al cambiar clases de Tailwind en static/ o al actualizar una
# librería. Necesita Node/npm (solo en desarrollo; la app no lo usa).
#
#   ./scripts/build-web-vendor.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENDOR="${ROOT}/static/vendor"
TAILWIND_VERSION="3.4.19"
MARKED_VERSION="12.0.2"
DOMPURIFY_VERSION="3.2.4"
DMP_VERSION="1.0.5"
FONT_VERSION="5.3.0"

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
(
	cd "${TMP}"
	npm init -y >/dev/null
	npm install --silent --no-audit --no-fund \
		"tailwindcss@${TAILWIND_VERSION}" "marked@${MARKED_VERSION}" \
		"dompurify@${DOMPURIFY_VERSION}" "diff-match-patch@${DMP_VERSION}" \
		"@fontsource/plus-jakarta-sans@${FONT_VERSION}"
)
NM="${TMP}/node_modules"

rm -rf "${VENDOR}"
mkdir -p "${VENDOR}/fonts" "${VENDOR}/licenses"

# Tailwind: CSS estático con solo las clases que usan index.html y app.js.
(cd "${ROOT}" && "${NM}/.bin/tailwindcss" \
	-c tailwind.config.js \
	-i scripts/web-vendor/tailwind.input.css \
	-o static/vendor/tailwind.css --minify)

# Librerías JS.
cp "${NM}/marked/marked.min.js" "${VENDOR}/marked.min.js"
cp "${NM}/dompurify/dist/purify.min.js" "${VENDOR}/purify.min.js"
cp "${NM}/diff-match-patch/index.js" "${VENDOR}/diff-match-patch.js"

# Fuente Plus Jakarta Sans (latin y latin-ext, pesos 400–700), solo woff2.
FS="${NM}/@fontsource/plus-jakarta-sans"
: >"${VENDOR}/fonts.css"
for w in 400 500 600 700; do
	for sub in latin-ext latin; do
		f="plus-jakarta-sans-${sub}-${w}-normal.woff2"
		cp "${FS}/files/${f}" "${VENDOR}/fonts/${f}"
		# Copia el bloque @font-face del subconjunto, con la ruta local y sin woff.
		awk -v tag="/* plus-jakarta-sans-${sub}-${w}-normal */" '
			$0 == tag { on = 1 }
			on { print }
			on && /^}/ { exit }
		' "${FS}/${w}.css" |
			sed -E "s#url\(\./files/([^)]*)\.woff2\) format\('woff2'\), url\(\./files/[^)]*\.woff\) format\('woff'\)#url(/static/vendor/fonts/\1.woff2) format('woff2')#" \
				>>"${VENDOR}/fonts.css"
		echo >>"${VENDOR}/fonts.css"
	done
done

# Licencias.
cp "${NM}/tailwindcss/LICENSE" "${VENDOR}/licenses/tailwindcss.LICENSE"
cp "${NM}/marked/LICENSE.md" "${VENDOR}/licenses/marked.LICENSE.md"
cp "${NM}/dompurify/LICENSE" "${VENDOR}/licenses/dompurify.LICENSE"
cp "${NM}/diff-match-patch/LICENSE" "${VENDOR}/licenses/diff-match-patch.LICENSE" 2>/dev/null || true
cp "${FS}/LICENSE" "${VENDOR}/licenses/plus-jakarta-sans.OFL.txt"

cat >"${VENDOR}/README.md" <<README
# static/vendor

Generado por \`scripts/build-web-vendor.sh\`; no editar a mano.

| Recurso | Versión | Licencia |
| --- | --- | --- |
| Tailwind CSS (CSS compilado) | ${TAILWIND_VERSION} | MIT |
| marked | ${MARKED_VERSION} | MIT |
| DOMPurify | ${DOMPURIFY_VERSION} | Apache-2.0 / MPL-2.0 |
| diff-match-patch | ${DMP_VERSION} | Apache-2.0 |
| Plus Jakarta Sans (@fontsource) | ${FONT_VERSION} | SIL OFL 1.1 |

La interfaz no hace ninguna petición a terceros: todo se sirve desde \`/static\`.
README
echo "static/vendor regenerado: $(du -sh "${VENDOR}" | cut -f1)"
