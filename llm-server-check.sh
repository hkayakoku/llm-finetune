#!/usr/bin/env bash
# --- burayı doldurun ---
BASE="http://SUNUCU:PORT/v1"   # OpenAI uyumlu adres, /v1 ile biten kök
KEY=""                         # anahtar yoksa boş bırakın
CHAT="sohbet-modeli"           # metin modeli
VISION="gorsel-model"          # görsel model (yoksa CHAT ile aynı)
EMBED="embedding-modeli"
RERANK="rerank-modeli"         # yoksa boş bırakın
# -----------------------
exec > >(tee sonuc.txt) 2>&1
H=(-H "Content-Type: application/json"); [ -n "$KEY" ] && H+=(-H "Authorization: Bearer $KEY")
ROOT="${BASE%/v1}"
t() { echo; echo "== $1"; }
c() { curl -s -m 120 -w "\n[HTTP %{http_code}]\n" "${H[@]}" "$@" | head -c 1500; echo; }
IMG="iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="

t "1 model listesi";  c "$BASE/models"
t "2 sunucu türü"
for p in /version /get_server_info /props /info /api/version; do
  printf -- "-- %s: " "$p"; curl -s -m 10 "${H[@]}" "$ROOT$p" | head -c 300; echo
done
t "3 sohbet (sade)"
c "$BASE/chat/completions" -d "{\"model\":\"$CHAT\",\"messages\":[{\"role\":\"user\",\"content\":\"Yalniz OK yaz\"}],\"max_tokens\":20,\"temperature\":0}"
t "4 sohbet + reasoning_effort"
c "$BASE/chat/completions" -d "{\"model\":\"$CHAT\",\"messages\":[{\"role\":\"user\",\"content\":\"Yalniz OK yaz\"}],\"max_tokens\":300,\"reasoning_effort\":\"medium\"}"
t "5 sohbet + chat_template_kwargs (dusunme kapali)"
c "$BASE/chat/completions" -d "{\"model\":\"$CHAT\",\"messages\":[{\"role\":\"user\",\"content\":\"Yalniz OK yaz\"}],\"max_tokens\":20,\"chat_template_kwargs\":{\"enable_thinking\":false}}"
t "6 JSON cevap"
c "$BASE/chat/completions" -d "{\"model\":\"$CHAT\",\"messages\":[{\"role\":\"user\",\"content\":\"{\\\"ok\\\": true} JSON nesnesini aynen yaz\"}],\"max_tokens\":50,\"temperature\":0,\"response_format\":{\"type\":\"json_object\"}}"
t "7 arac cagrisi"
c "$BASE/chat/completions" -d "{\"model\":\"$CHAT\",\"messages\":[{\"role\":\"user\",\"content\":\"U1 parcasina bak\"}],\"max_tokens\":200,\"tools\":[{\"type\":\"function\",\"function\":{\"name\":\"part\",\"description\":\"Parca bilgisi\",\"parameters\":{\"type\":\"object\",\"properties\":{\"ref\":{\"type\":\"string\"}},\"required\":[\"ref\"]}}}],\"tool_choice\":\"auto\"}"
t "8 akis (stream) + kullanim"
curl -s -m 120 -N "${H[@]}" "$BASE/chat/completions" -d "{\"model\":\"$CHAT\",\"messages\":[{\"role\":\"user\",\"content\":\"Yalniz OK yaz\"}],\"max_tokens\":20,\"stream\":true,\"stream_options\":{\"include_usage\":true}}" | tail -c 600; echo
t "9 gorsel"
c "$BASE/chat/completions" -d "{\"model\":\"$VISION\",\"messages\":[{\"role\":\"user\",\"content\":[{\"type\":\"text\",\"text\":\"Bu resimde ne renk var?\"},{\"type\":\"image_url\",\"image_url\":{\"url\":\"data:image/png;base64,$IMG\"}}]}],\"max_tokens\":30}"
t "10 embedding boyutu"
curl -s -m 60 "${H[@]}" "$BASE/embeddings" -d "{\"model\":\"$EMBED\",\"input\":[\"SchemaSense\"]}" | python3 -c "import sys,json; d=json.load(sys.stdin); print('boyut:', len(d['data'][0]['embedding'])) if 'data' in d else print(d)"
t "11 rerank"
for p in "$BASE/rerank" "$ROOT/rerank" "$ROOT/v1/rerank"; do echo "-- $p"; c "$p" -d "{\"model\":\"$RERANK\",\"query\":\"cikis gerilimi\",\"documents\":[\"Regulator cikisi 3.3 V\",\"Konnektor pin araligi 2.54 mm\"]}"; done
t "12 ozel OCR ucu"
c "$BASE/ocr" -d "{\"model\":\"$VISION\",\"image\":\"data:image/png;base64,$IMG\"}"
