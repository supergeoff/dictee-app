#!/usr/bin/env bash
# Teste, construit et contrôle l'APK de release de Dictée. Le workflow release le lance
# au tag v*, puis publie la release GitHub.
#
# Usage : scripts/release.sh [v<version>] [-- arguments Gradle]
#
# Le script lit la version dans app/build.gradle.kts et refuse un tag qui en porte une autre.
# Il construit l'APK signé avec le trousseau désigné par l'environnement, contrôle sa signature,
# puis écrit l'APK et les notes dans build/release/. Il ne crée ni tag ni release. Gradle est
# lancé sans daemon et reçoit seul les mots de passe, que le script efface dès qu'il a fini.
#
# Variables d'environnement :
#   DICTEE_KEYSTORE           chemin du trousseau, absolu ou relatif au dossier d'appel (obligatoire)
#   DICTEE_KEYSTORE_PASSWORD  mot de passe du trousseau (obligatoire)
#   DICTEE_KEY_ALIAS          alias de la clé dans le trousseau (obligatoire)
#   DICTEE_KEY_PASSWORD       mot de passe de la clé (celui du trousseau si absent)
#   DICTEE_EXPECTED_SHA1      empreinte SHA-1 attendue du certificat (facultative)

set -euo pipefail

fail() {
  echo "Erreur : $*" >&2
  exit 1
}

info() {
  echo "==> $*"
}

warn() {
  echo "Attention : $*" >&2
}

# Affiche une empreinte hexadécimale en majuscules, séparée par des deux-points.
format_sha1() {
  printf '%s' "$1" | tr 'a-f' 'A-F' | sed 's/../&:/g; s/:$//'
}

usage() {
  awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "${BASH_SOURCE[0]}"
}

asked_tag=""
gradle_args=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    v*) asked_tag="$1" ;;
    -h | --help)
      usage
      exit 0
      ;;
    --)
      shift
      gradle_args=("$@")
      break
      ;;
    *)
      echo "Erreur : option inconnue $1." >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

# Les mots de passe restent dans des variables du script, hors de l'environnement des
# commandes : seul Gradle les reçoit, par l'appel de la construction.
export -n DICTEE_KEYSTORE_PASSWORD DICTEE_KEY_PASSWORD

# Un chemin de trousseau relatif se lit depuis le dossier d'où le script est lancé :
# Gradle reçoit toujours un chemin absolu.
if [ -n "${DICTEE_KEYSTORE:-}" ]; then
  case "$DICTEE_KEYSTORE" in
    /*) ;;
    *) DICTEE_KEYSTORE="$PWD/$DICTEE_KEYSTORE" ;;
  esac
  export DICTEE_KEYSTORE
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# La version se lit et se contrôle avant tout autre contrôle.
version="$(sed -n 's/^[[:space:]]*versionName = "\([^"]*\)".*/\1/p' app/build.gradle.kts | head -n 1)"
[ -n "$version" ] || fail "versionName est introuvable dans app/build.gradle.kts."
version_format='^[0-9]+\.[0-9]+\.[0-9]+$'
[[ "$version" =~ $version_format ]] || fail "versionName « $version » n'a pas la forme X.Y.Z."
tag="v$version"
[ -z "$asked_tag" ] || [ "$asked_tag" = "$tag" ] || fail "Le tag $asked_tag ne porte pas la version $version de app/build.gradle.kts."
info "Version $version, tag $tag"

# Retrouve apksigner dans la plus récente version stable des build-tools du SDK Android.
find_apksigner() {
  local sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  if [ -z "$sdk" ] && [ -f local.properties ]; then
    sdk="$(sed -n 's/^sdk\.dir=//p' local.properties | head -n 1)"
  fi
  [ -n "$sdk" ] || fail "SDK Android introuvable : définissez ANDROID_HOME ou sdk.dir dans local.properties."
  [ -d "$sdk/build-tools" ] || fail "Le dossier $sdk/build-tools n'existe pas."
  local build_tools
  while IFS= read -r build_tools; do
    if [ -x "$sdk/build-tools/$build_tools/apksigner" ]; then
      echo "$sdk/build-tools/$build_tools/apksigner"
      return 0
    fi
  done < <(ls -1 "$sdk/build-tools" | { grep -v -- '-' || true; } | sort -rV)
  fail "apksigner est introuvable dans $sdk/build-tools (les préversions sont ignorées)."
}

command -v git > /dev/null || fail "git est introuvable."

# Contrôles avant toute construction.
if [ -n "$(git status --porcelain)" ]; then
  git status --short >&2
  fail "L'arbre git est modifié. Validez ou retirez les changements ci-dessus avant de publier."
fi

[ -n "${DICTEE_KEYSTORE:-}" ] || fail "DICTEE_KEYSTORE n'est pas défini : sans trousseau, l'APK n'est pas signé."
[ -f "$DICTEE_KEYSTORE" ] || fail "Le trousseau $DICTEE_KEYSTORE n'existe pas."
[ -n "${DICTEE_KEYSTORE_PASSWORD:-}" ] || fail "DICTEE_KEYSTORE_PASSWORD n'est pas défini."
[ -n "${DICTEE_KEY_ALIAS:-}" ] || fail "DICTEE_KEY_ALIAS n'est pas défini."

expected_sha1=""
if [ -n "${DICTEE_EXPECTED_SHA1:-}" ]; then
  expected_sha1="$(printf '%s' "$DICTEE_EXPECTED_SHA1" | tr -d ': ' | tr 'A-F' 'a-f')"
  case "$expected_sha1" in
    *[!0-9a-f]* | "") fail "DICTEE_EXPECTED_SHA1 n'est pas une empreinte SHA-1 valide." ;;
  esac
  [ "${#expected_sha1}" -eq 40 ] || fail "DICTEE_EXPECTED_SHA1 doit compter 40 chiffres hexadécimaux."
else
  warn "DICTEE_EXPECTED_SHA1 n'est pas défini : la clé de signature n'est pas contrôlée. Une mauvaise clé empêche la mise à jour des installations existantes et l'accès à Drive, car l'identifiant OAuth de Google Cloud est lié à l'empreinte SHA-1 de la clé."
fi

apksigner="$(find_apksigner)"

# Construction.
info "Tests et construction de l'APK de release"
DICTEE_KEYSTORE_PASSWORD="${DICTEE_KEYSTORE_PASSWORD:-}" DICTEE_KEY_PASSWORD="${DICTEE_KEY_PASSWORD:-}" \
  ./gradlew --no-daemon -Pkotlin.compiler.execution.strategy=in-process \
  testDebugUnitTest assembleRelease ${gradle_args[@]+"${gradle_args[@]}"} \
  || fail "La construction a échoué. Rien n'a été publié."

# Les mots de passe ne servent plus : le script les efface avant apksigner, git et gh.
unset DICTEE_KEYSTORE_PASSWORD DICTEE_KEY_PASSWORD

apk="app/build/outputs/apk/release/app-release.apk"
[ -f "$apk" ] || fail "L'APK signé $apk est introuvable. Vérifiez les variables DICTEE_*."

# Contrôle de la signature.
info "Contrôle de la signature"
certs="$("$apksigner" verify --print-certs "$apk" 2>&1)" \
  || fail "apksigner refuse l'APK :"$'\n'"$certs"
# Le début de la ligne change selon la version d'apksigner : « Signer #1 », « V3 Signer: »…
sha1="$(printf '%s\n' "$certs" | sed -n '/^Source Stamp/d; s/^.*[Ss]igner.* certificate SHA-1 digest: //p' | head -n 1)"
[ -n "$sha1" ] || fail "L'empreinte SHA-1 du certificat est introuvable dans la sortie d'apksigner :"$'\n'"$certs"
sha1_display="$(format_sha1 "$sha1")"
info "Empreinte SHA-1 du certificat : $sha1_display"
if [ -n "$expected_sha1" ] && [ "$sha1" != "$expected_sha1" ]; then
  fail "L'empreinte du certificat ne correspond pas à DICTEE_EXPECTED_SHA1 (attendue $(format_sha1 "$expected_sha1"), obtenue $sha1_display). Rien n'a été publié."
fi

mkdir -p build/release
asset="build/release/dictee-$version.apk"
cp "$apk" "$asset"
printf '%s\n' "Dictée $version. Téléchargez dictee-$version.apk, puis autorisez l'installation depuis votre navigateur ou votre gestionnaire de fichiers. Empreinte SHA-1 du certificat de signature : $sha1_display." > "build/release/notes-$version.md"
info "APK prêt : $asset"
