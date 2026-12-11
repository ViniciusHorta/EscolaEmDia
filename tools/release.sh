#!/usr/bin/env bash
# Publica uma release nas lojas a partir deste Mac, com a configuração de PRODUÇÃO.
#   tools/release.sh check              Verifica tudo antes de compilar (não envia nada)
#   tools/release.sh notes              Mostra o texto «O que há de novo» da nota da versão
#   tools/release.sh android [faixa]    Compila o .aab e envia para o Google Play (faixa: internal por omissão)
#   tools/release.sh ios                Compila o .ipa e envia para o TestFlight (App Store Connect)
#   tools/release.sh all [faixa]        Android e iOS
# A versão vem do pubspec.yaml; a nota, de docs/release-notes/<versão>.md.
# Credenciais (fora do git), em supabase/functions/.env.production:
#   GOOGLE_PLAY_SERVICE_ACCOUNT, PLAY_PACKAGE_NAME            (Google Play — já existem)
#   ASC_KEY_ID, ASC_ISSUER_ID                                 (App Store Connect → Utilizadores e acesso →
#                                                              Integrações → Chaves da equipa; papel «App Manager»)
#   A chave .p8 fica em ~/.appstoreconnect/private_keys/AuthKey_<ASC_KEY_ID>.p8
set -euo pipefail
cd "$(dirname "$0")/.."

PROD_REF="hhgxxvvreyhigxynrgmv"
ENV_FILE="supabase/functions/.env.production"
VERSION=$(grep -E '^version:' pubspec.yaml | awk '{print $2}')
NOTES_FILE="docs/release-notes/${VERSION}.md"
problems=0
bad()  { echo "  ✗ $*"; problems=$((problems + 1)); }
ok()   { echo "  ✓ $*"; }
warn() { echo "  ! $*"; }

store_text() { # texto entre «## Notas para as lojas» e a secção seguinte, só as linhas com «>»
  awk '/^## Notas para as lojas/{f=1;next} /^## /{f=0} f && /^>/{sub(/^> ?/,""); print}' "$NOTES_FILE"
}

load_env() { [ -f "$ENV_FILE" ] && { set -a; . "$ENV_FILE"; set +a; } || true; }

check() {
  echo "Versão $VERSION"
  echo "Git"
  [ -z "$(git status --porcelain)" ] && ok "árvore de trabalho limpa" || bad "há alterações por commitar (git status)"
  branch=$(git branch --show-current)
  case "$branch" in main|"release/$VERSION") ok "branch: $branch" ;; *) warn "branch «$branch» (esperado main ou release/$VERSION)" ;; esac
  echo "Nota da versão"
  if [ -f "$NOTES_FILE" ]; then
    ok "$NOTES_FILE"
    n=$(store_text | tr -d '\n' | wc -m | tr -d ' ')
    [ "$n" -gt 10 ] && [ "$n" -le 500 ] && ok "texto para as lojas: $n caracteres" || bad "texto para as lojas com $n caracteres (preciso de 10 a 500)"
  else bad "falta $NOTES_FILE"; fi
  echo "Configuração de produção"
  grep -q "$PROD_REF" lib/core/config/supabase_config.dart && ok "o app aponta ao Supabase de produção ($PROD_REF)" \
    || bad "supabase_config.dart não aponta ao projeto de produção"
  grep -q "ivtnjputmlsvbuakrzdw" lib/core/config/supabase_config.dart && bad "supabase_config.dart contém a ref do staging"
  echo "Ficheiros locais"
  for f in android/key.properties android/app/google-services.json ios/Runner/GoogleService-Info.plist; do
    [ -f "$f" ] && ok "$f" || bad "falta $f"; done
  echo "Credenciais"
  load_env
  [ -f "$ENV_FILE" ] || bad "falta $ENV_FILE"
  [ -n "${GOOGLE_PLAY_SERVICE_ACCOUNT:-}" ] && [ -n "${PLAY_PACKAGE_NAME:-}" ] && ok "Google Play" || bad "faltam GOOGLE_PLAY_SERVICE_ACCOUNT / PLAY_PACKAGE_NAME em $ENV_FILE"
  if [ -n "${ASC_KEY_ID:-}" ] && [ -n "${ASC_ISSUER_ID:-}" ]; then
    [ -f "$HOME/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8" ] && ok "App Store Connect (chave $ASC_KEY_ID)" \
      || bad "falta ~/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8"
  else bad "faltam ASC_KEY_ID e ASC_ISSUER_ID em $ENV_FILE (App Store Connect → Integrações → Chaves da equipa)"; fi
  security find-identity -v -p codesigning 2>/dev/null | grep -q "Apple Distribution" && ok "certificado Apple Distribution" || bad "sem certificado Apple Distribution no chaveiro"
  echo "Servidor de produção (tem de estar pronto ANTES das lojas)"
  out=$(supabase db push --remote="$PROD_REF" --dry-run 2>&1 || true)
  if grep -q '"upToDate":true' <<<"$out"; then ok "migrations em dia"
  else
    pending=$(grep -oE '[0-9]{12}_[a-z0-9_]+\.sql' <<<"$out" | sort -u | tr '\n' ' ')
    bad "migrations pendentes em produção: ${pending:-(não foi possível verificar)}"
  fi
  echo
  [ "$problems" -eq 0 ] && echo "Tudo pronto para publicar." || { echo "$problems problema(s) por resolver."; return 1; }
}

build_android() {
  echo "→ A compilar o .aab ($VERSION, produção)…"
  flutter build appbundle --release
}

upload_android() {
  track="${1:-internal}"
  if [ "$track" = "production" ]; then
    read -r -p "Publicar a $VERSION em PRODUÇÃO no Google Play (100% dos utilizadores)? Escreve a versão para confirmar: " answer
    [ "$answer" = "$VERSION" ] || { echo "Cancelado."; exit 1; }
  fi
  PLAY_ENV_FILE="$ENV_FILE" RELEASE_NOTES="$(store_text)" tools/play-upload.sh "$track"
}

build_ios() {
  echo "→ A compilar o .ipa ($VERSION, produção)…"
  flutter build ipa --release
}

upload_ios() {
  load_env
  ipa=$(ls -t build/ios/ipa/*.ipa 2>/dev/null | head -1)
  [ -n "$ipa" ] || { echo "Não encontrei build/ios/ipa/*.ipa"; exit 1; }
  echo "→ A enviar $ipa para o App Store Connect…"
  xcrun altool --upload-app -f "$ipa" -t ios --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID"
  echo "✓ Enviado. O TestFlight demora alguns minutos a processar a build $VERSION."
  echo "  Texto «O que há de novo» (cola na versão no App Store Connect, se ainda não o fizeste):"
  store_text | sed 's/^/    /'
}

cmd="${1:-}"; shift || true
case "$cmd" in
  check) check ;;
  notes) [ -f "$NOTES_FILE" ] || { echo "Falta $NOTES_FILE"; exit 1; }; store_text ;;
  android) check; build_android; upload_android "$@" ;;
  ios) check; build_ios; upload_ios ;;
  all) check; build_android; upload_android "$@"; build_ios; upload_ios ;;
  *) sed -n 2,9p "$0"; exit 1 ;;
esac
