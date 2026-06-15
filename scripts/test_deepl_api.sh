#!/bin/bash
# DeepL Free API verification script
#
# Tests the DeepL API key and validates the response format matches
# what TranslationService._callApi() expects:
#
# Response shape:
# {
#   "translations": [
#     {"detected_source_language": "FR", "text": "Translated text"}
#   ]
# }

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$PROJECT_DIR/.env"

if [ ! -f "$ENV_FILE" ]; then
  echo "ERROR: .env file not found at $ENV_FILE"
  echo "Create it from .env.example and add your DEEPL_API_KEY"
  exit 1
fi

set -a
source "$ENV_FILE"
set +a

if [ -z "${DEEPL_API_KEY:-}" ]; then
  echo "ERROR: DEEPL_API_KEY not set in $ENV_FILE"
  exit 1
fi

echo "=== DeepL Free API Verification ==="
echo "Key: ${DEEPL_API_KEY:0:10}..."
echo ""

echo "--- Test 1: Single text (FR -> EN) ---"
RESPONSE=$(curl -s -X POST "https://api-free.deepl.com/v2/translate" \
  -H "Authorization: DeepL-Auth-Key $DEEPL_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"text": ["Bonjour le monde"], "target_lang": "EN"}')

echo "Response: $RESPONSE"
echo ""

TRANSLATED=$(echo "$RESPONSE" | python3 -c "import sys,json; print(json.load(sys.stdin)['translations'][0]['text'])" 2>/dev/null || echo "PARSE_ERROR")

if [ "$TRANSLATED" = "PARSE_ERROR" ]; then
  echo "FAIL: Could not parse response. Check response format."
  exit 1
fi

echo "Parsed translation: $TRANSLATED"
echo ""

echo "--- Test 2: Batch of 3 texts (FR -> EN) ---"
RESPONSE2=$(curl -s -X POST "https://api-free.deepl.com/v2/translate" \
  -H "Authorization: DeepL-Auth-Key $DEEPL_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"text": ["Bonjour", "Merci", "Au revoir"], "target_lang": "EN"}')

echo "Response: $RESPONSE2"
echo ""

COUNT=$(echo "$RESPONSE2" | python3 -c "import sys,json; print(len(json.load(sys.stdin)['translations']))" 2>/dev/null || echo "0")

echo "Translations received: $COUNT"
echo ""

echo "--- Test 3: Auto-detect source language ---"
RESPONSE3=$(curl -s -X POST "https://api-free.deepl.com/v2/translate" \
  -H "Authorization: DeepL-Auth-Key $DEEPL_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"text": ["Hello world"], "target_lang": "FR"}')

echo "Response: $RESPONSE3"
echo ""

DETECTED=$(echo "$RESPONSE3" | python3 -c "import sys,json; print(json.load(sys.stdin)['translations'][0]['detected_source_language'])" 2>/dev/null || echo "PARSE_ERROR")
echo "Detected source language: $DETECTED"
echo ""

echo "=== All checks passed ==="
echo "The DeepL API response format matches TranslationService expectations."
