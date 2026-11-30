#!/usr/bin/env bash
# package-appstore.sh — prepara MDTranslator para la Mac App Store a partir de un
# archivo de Xcode del target «MDTranslator App Store» (sin Sparkle, con sandbox).
#
# Por qué existe: Xcode firma la app, pero NO firma el Python suelto de
# Contents/Resources/python con los entitlements que exige el sandbox. El
# intérprete (y cualquier ejecutable que lance la app) debe llevar solo
# app-sandbox + inherit; si no, App Store Connect rechaza el paquete o el
# backend no arranca. Mismo método que se validó con Extractor-URL.
#
# Pasos:
#   1. Copia el .app del archivo (.xcarchive) a .build-cache/appstore/.
#   2. Quita _tkinter y Tcl/Tk (no se usan; enlazan APIs privadas) y comprueba
#      que no queda la cadena itms-services (guideline 2.5.2).
#   3. Añade PrivacyInfo.xcprivacy y el perfil de aprovisionamiento.
#   4. Firma de dentro a fuera con Apple Distribution: librerías sin
#      entitlements, ejecutables de Resources con app-sandbox + inherit y el .app
#      con scripts/appstore/app.entitlements + application-identifier.
#   5. Comprobaciones y productbuild firmado → .build-cache/appstore/MDTranslator-<versión>-<build>.pkg
#   6. Con UPLOAD=1 valida y sube con altool (clave de API de App Store Connect).
#
# USO (desde la raíz del repo):
#   APPSTORE_IDENTITY="Apple Distribution: Eugenio de Frutos Sanchez (V29BTBRY6G)" \
#   INSTALLER_IDENTITY="3rd Party Mac Developer Installer: Eugenio de Frutos Sanchez (V29BTBRY6G)" \
#   scripts/package-appstore.sh
#
# Variables:
#   ARCHIVE               Ruta al .xcarchive. Por defecto, el más reciente de
#                         ~/Library/Developer/Xcode/Archives cuyo .app sea
#                         com.edefrutos.md-translator.appstore.
#   PROVISIONING_PROFILE  Perfil «Mac App Store» del bundle ID. Si falta, se usa
#                         el embedded.provisionprofile que ya trae el archivo.
#   UPLOAD=1 ASC_KEY_ID=… ASC_ISSUER_ID=…   subida con altool (.p8 en
#                         ~/.appstoreconnect/private_keys/AuthKey_<ID>.p8).
# Sin UPLOAD=1, sube el .pkg con Transporter.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE_ID="com.edefrutos.md-translator.appstore"
TEAM_ID="V29BTBRY6G"
OUT_DIR="${ROOT}/.build-cache/appstore"
APP="${OUT_DIR}/MDTranslator.app"
APP_ENTITLEMENTS_SRC="${ROOT}/scripts/appstore/app.entitlements"
CHILD_ENTITLEMENTS="${ROOT}/scripts/appstore/python-child.entitlements"
PRIVACY="${ROOT}/macos/MDTranslator/PrivacyInfo.xcprivacy"
PLISTBUDDY="/usr/libexec/PlistBuddy"

IDENTITY="${APPSTORE_IDENTITY:?Define APPSTORE_IDENTITY (Apple Distribution)}"
: "${INSTALLER_IDENTITY:?Define INSTALLER_IDENTITY (3rd Party Mac Developer Installer)}"

# ── 1. Archivo de Xcode ──────────────────────────────────────────────────────
if [[ -z "${ARCHIVE:-}" ]]; then
	while IFS= read -r a; do
		info="${a}/Products/Applications/MDTranslator.app/Contents/Info.plist"
		[[ -f "${info}" ]] || continue
		if [[ "$("${PLISTBUDDY}" -c 'Print :CFBundleIdentifier' "${info}" 2>/dev/null)" == "${BUNDLE_ID}" ]]; then
			ARCHIVE="${a}"
			break
		fi
	done < <(ls -1dt "${HOME}/Library/Developer/Xcode/Archives"/*/*.xcarchive 2>/dev/null)
fi
[[ -n "${ARCHIVE:-}" && -d "${ARCHIVE}" ]] || {
	echo "Error: no encuentro un archivo de «MDTranslator App Store». En Xcode: esquema" >&2
	echo "«MDTranslator App Store» → Product → Archive, o indica ARCHIVE=…" >&2
	exit 1
}
echo "Archivo: ${ARCHIVE}"

# Limpieza del resultado anterior. En volúmenes externos, Finder o Spotlight pueden
# recrear ficheros mientras se borra («Directory not empty»): se reintenta y, si
# aun así queda algo, se aparta con otro nombre.
if [[ -e "${OUT_DIR}" ]]; then
	chflags -R nouchg "${OUT_DIR}" 2>/dev/null || true
	rm -rf "${OUT_DIR}" 2>/dev/null || { sleep 2; rm -rf "${OUT_DIR}" 2>/dev/null || true; }
	if [[ -e "${OUT_DIR}" ]]; then
		old="${OUT_DIR}.old-$(date +%Y%m%d-%H%M%S)"
		mv "${OUT_DIR}" "${old}"
		echo "Aviso: no se pudo borrar el resultado anterior; queda en ${old} (bórralo a mano)."
	fi
fi
mkdir -p "${OUT_DIR}"
ditto "${ARCHIVE}/Products/Applications/MDTranslator.app" "${APP}"

INFO="${APP}/Contents/Info.plist"
VERSION="$("${PLISTBUDDY}" -c 'Print :CFBundleShortVersionString' "${INFO}")"
BUILD="$("${PLISTBUDDY}" -c 'Print :CFBundleVersion' "${INFO}")"
echo "Versión ${VERSION} (${BUILD})"
[[ "$("${PLISTBUDDY}" -c 'Print :CFBundleIdentifier' "${INFO}")" == "${BUNDLE_ID}" ]] || {
	echo "Error: el .app no es ${BUNDLE_ID} (¿archivaste el target equivocado?)." >&2
	exit 1
}

"${PLISTBUDDY}" -c 'Print :LSApplicationCategoryType' "${INFO}" >/dev/null 2>&1 || {
	echo "Error: falta LSApplicationCategoryType en el Info.plist (ITMS-90242). Vuelve a archivar." >&2
	exit 1
}

# ── 2. Limpieza del Python embebido ─────────────────────────────────────────
PY="${APP}/Contents/Resources/python"
[[ -x "${PY}/bin/python3" || -L "${PY}/bin/python3" ]] || {
	echo "Error: falta Contents/Resources/python (ejecuta scripts/build-python-bundle.sh y vuelve a archivar)." >&2
	exit 1
}
find "${PY}" \( -name '_tkinter*' -o -iname 'libtcl*' -o -iname 'libtk*' \) -prune -exec rm -rf {} +
rm -rf "${PY}/lib/tcl"* "${PY}/lib/tk"* "${PY}/lib/itcl"* "${PY}/lib/thread"* "${PY}/lib/python3.11/tkinter" "${PY}/lib/python3.11/idlelib"
# Cachés de bytecode y rutas de compilación que no deben viajar en el paquete.
find "${APP}/Contents/Resources" -name '__pycache__' -type d -prune -exec rm -rf {} +

itms_hits="$(grep -rl --binary-files=text 'itms-services' "${APP}" || true)"
if [[ -n "${itms_hits}" ]]; then
	echo "Error: el .app contiene la cadena itms-services (guideline 2.5.2):" >&2
	echo "${itms_hits}" >&2
	exit 1
fi
echo "Sin itms-services: OK"

# ── 3. Manifiesto de privacidad y perfil ────────────────────────────────────
cp "${PRIVACY}" "${APP}/Contents/Resources/PrivacyInfo.xcprivacy"
# Sin PROVISIONING_PROFILE, busca un perfil de distribución Mac App Store del bundle ID
# entre los que gestiona Xcode (vigente, sin lista de dispositivos).
if [[ -z "${PROVISIONING_PROFILE:-}" && ! -f "${APP}/Contents/embedded.provisionprofile" ]]; then
	now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
	for d in "${HOME}/Library/Developer/Xcode/UserData/Provisioning Profiles" "${HOME}/Library/MobileDevice/Provisioning Profiles" "${HOME}/Downloads"; do
		[[ -d "${d}" ]] || continue
		while IFS= read -r -d '' prof; do
			plist="${OUT_DIR}/perfil.plist"
			security cms -D -i "${prof}" >"${plist}" 2>/dev/null || continue
			appid="$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.application-identifier' "${plist}" 2>/dev/null || true)"
			[[ "${appid}" == "${TEAM_ID}.${BUNDLE_ID}" ]] || continue
			/usr/libexec/PlistBuddy -c 'Print :ProvisionedDevices' "${plist}" >/dev/null 2>&1 && continue   # desarrollo
			/usr/libexec/PlistBuddy -c 'Print :ProvisionsAllDevices' "${plist}" >/dev/null 2>&1 && continue # Developer ID
			exp="$(/usr/libexec/PlistBuddy -c 'Print :ExpirationDate' "${plist}" 2>/dev/null || true)"
			exp_iso="$(date -j -u -f '%a %b %d %T %Z %Y' "${exp}" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || echo 9999)"
			[[ "${exp_iso}" > "${now}" ]] || continue
			PROVISIONING_PROFILE="${prof}"
			echo "Perfil encontrado: $(/usr/libexec/PlistBuddy -c 'Print :Name' "${plist}") (${prof})"
			break 2
		done < <(find "${d}" -maxdepth 1 -name '*.provisionprofile' -print0 2>/dev/null)
	done
fi
if [[ -n "${PROVISIONING_PROFILE:-}" ]]; then
	cp "${PROVISIONING_PROFILE}" "${APP}/Contents/embedded.provisionprofile"
fi
[[ -f "${APP}/Contents/embedded.provisionprofile" ]] || {
	echo "Error: no encuentro un perfil de distribución Mac App Store vigente para ${BUNDLE_ID}." >&2
	echo "Créalo en developer.apple.com → Profiles → + → «Mac App Store Connect»," >&2
	echo "descárgalo a ~/Downloads y vuelve a ejecutar (o pásalo con PROVISIONING_PROFILE=…)." >&2
	exit 1
}

# El perfil solo admite los certificados que lleva dentro (ITMS-90284). Se firma con
# el SHA-1 de uno de ellos que esté en el llavero, ignorando el nombre de APPSTORE_IDENTITY
# si hay varios «Apple Distribution».
prof_plist="${OUT_DIR}/embedded.plist"
security cms -D -i "${APP}/Contents/embedded.provisionprofile" >"${prof_plist}"
keychain_ids="$(security find-identity -v -p codesigning)"
SIGN_SHA1=""
i=0
while cert_b64="$(plutil -extract "DeveloperCertificates.${i}" raw -o - "${prof_plist}" 2>/dev/null)"; do
	sha1="$(base64 -D <<<"${cert_b64}" | openssl x509 -inform DER -noout -fingerprint -sha1 | sed 's/.*=//; s/://g')"
	subj="$(base64 -D <<<"${cert_b64}" | openssl x509 -inform DER -noout -subject -enddate | tr '\n' ' ')"
	echo "Certificado del perfil: ${sha1} ${subj}"
	if grep -q "${sha1}" <<<"${keychain_ids}"; then
		SIGN_SHA1="${sha1}"
	fi
	i=$((i + 1))
done
[[ -n "${SIGN_SHA1}" ]] || {
	echo "Error: ninguno de los certificados del perfil está en tu llavero con su clave privada." >&2
	echo "Identidades disponibles:" >&2
	echo "${keychain_ids}" >&2
	echo "Regenera el perfil en developer.apple.com eligiendo el certificado Apple Distribution que sí tienes." >&2
	exit 1
}
IDENTITY="${SIGN_SHA1}"
echo "Se firmará con el certificado ${SIGN_SHA1} (el del perfil)."

APP_ENTITLEMENTS="${OUT_DIR}/app.entitlements"
cp "${APP_ENTITLEMENTS_SRC}" "${APP_ENTITLEMENTS}"
"${PLISTBUDDY}" -c "Add :com.apple.application-identifier string ${TEAM_ID}.${BUNDLE_ID}" "${APP_ENTITLEMENTS}"
"${PLISTBUDDY}" -c "Add :com.apple.developer.team-identifier string ${TEAM_ID}" "${APP_ENTITLEMENTS}"

# App Store Connect rechaza ficheros con cuarentena (ITMS 91109).
xattr -cr "${APP}"

# ── 4. Firma de dentro a fuera ───────────────────────────────────────────────
echo "Firmando con: ${IDENTITY}"
SIGN_FLAGS=(--force --options runtime --timestamp --sign "${IDENTITY}")

macho_list="${OUT_DIR}/macho.txt"
find "${APP}/Contents/Resources" -type f -print0 |
	while IFS= read -r -d '' f; do
		if file -b "${f}" | grep -q 'Mach-O'; then
			printf '%s\t%s\n' "$(awk -F/ '{print NF}' <<<"${f}")" "${f}"
		fi
	done | sort -rn | cut -f2- >"${macho_list}"

child_count=0
while IFS= read -r f; do
	if file -b "${f}" | grep -q 'executable'; then
		codesign "${SIGN_FLAGS[@]}" --entitlements "${CHILD_ENTITLEMENTS}" "${f}"
		child_count=$((child_count + 1))
	else
		codesign "${SIGN_FLAGS[@]}" "${f}"
	fi
done <"${macho_list}"
echo "Código nativo en Resources: $(wc -l <"${macho_list}" | tr -d ' ') ficheros (${child_count} ejecutables con sandbox heredado)"

for fw in "${APP}/Contents/Frameworks/"*; do
	[[ -e "${fw}" ]] || continue
	codesign "${SIGN_FLAGS[@]}" "${fw}"
done
codesign "${SIGN_FLAGS[@]}" --entitlements "${APP_ENTITLEMENTS}" "${APP}"

# ── 5. Comprobaciones ────────────────────────────────────────────────────────
echo ""
echo "Verificando firma…"
codesign --verify --deep --strict --verbose=2 "${APP}"

if "${PLISTBUDDY}" -c 'Print :SUFeedURL' "${INFO}" >/dev/null 2>&1; then
	echo "Error: Info.plist sigue teniendo SUFeedURL (Sparkle)." >&2
	exit 1
fi
if [[ -e "${APP}/Contents/Frameworks/Sparkle.framework" ]] || otool -L "${APP}/Contents/MacOS/MDTranslator" | grep -q Sparkle; then
	echo "Error: el .app sigue llevando o enlazando Sparkle." >&2
	exit 1
fi
echo "Sin Sparkle: OK"

while IFS= read -r f; do
	[[ -e "${f}" ]] || continue
	# La primera línea de otool -L es el propio fichero: se salta para no confundir
	# nombres como _testclinic con Tcl.
	if otool -L "${f}" 2>/dev/null | tail -n +2 | grep -qiE 'libtcl|libtk|Tcl\.framework|Tk\.framework'; then
		echo "Error: ${f} sigue enlazando Tcl/Tk." >&2
		exit 1
	fi
done <"${macho_list}"
echo "Sin _tkinter ni Tcl/Tk: OK"

python_bin="$(readlink -f "${PY}/bin/python3")"
child_ents="$(codesign -d --entitlements - "${python_bin}" 2>/dev/null || true)"
if [[ "${child_ents}" != *com.apple.security.inherit* ]]; then
	echo "Error: el intérprete (${python_bin}) no tiene com.apple.security.inherit." >&2
	exit 1
fi
echo "Intérprete con app-sandbox + inherit: OK"

app_ents="$(codesign -d --entitlements - "${APP}" 2>/dev/null || true)"
for k in com.apple.security.app-sandbox com.apple.security.network.client com.apple.security.network.server; do
	[[ "${app_ents}" == *"${k}"* ]] || { echo "Error: falta ${k} en la app." >&2; exit 1; }
done
echo "Entitlements de la app: OK"

if xattr -lr "${APP}" | grep -q 'com.apple.quarantine'; then
	echo "Error: quedan ficheros con com.apple.quarantine." >&2
	exit 1
fi
echo "Tamaño del .app: $(du -sh "${APP}" | cut -f1)"

# ── 6. Paquete y subida ─────────────────────────────────────────────────────
PKG="${OUT_DIR}/MDTranslator-${VERSION}-${BUILD}.pkg"
productbuild --component "${APP}" /Applications --sign "${INSTALLER_IDENTITY}" "${PKG}"
echo ""
echo "Paquete listo: ${PKG}"

if [[ "${UPLOAD:-0}" != "1" ]]; then
	echo "Súbelo con: open -a Transporter \"${PKG}\"  (cada subida necesita un build nuevo)."
	exit 0
fi
: "${ASC_KEY_ID:?Define ASC_KEY_ID}"
: "${ASC_ISSUER_ID:?Define ASC_ISSUER_ID}"
ALTOOL_ARGS=(--type macos -f "${PKG}" --apiKey "${ASC_KEY_ID}" --apiIssuer "${ASC_ISSUER_ID}")
xcrun altool --validate-app "${ALTOOL_ARGS[@]}"
xcrun altool --upload-app "${ALTOOL_ARGS[@]}"
echo "Subido. Aparecerá en TestFlight cuando App Store Connect lo procese."
