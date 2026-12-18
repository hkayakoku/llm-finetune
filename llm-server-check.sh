#!/usr/bin/env bash
BASE="http://SUNUCU:PORT/v1"; KEY=""; CHAT="DeepSeek-V4.1-Flash-1214"
H=(-H "Content-Type: application/json"); [ -n "$KEY" ] && H+=(-H "Authorization: Bearer $KEY")
exec > >(tee sonuc2.txt) 2>&1
echo "== modeller ve baglam uzunlugu"
curl -s -m 20 "${H[@]}" "$BASE/models" | python3 -c "import sys,json; [print(m.get('id'), m.get('max_model_len')) for m in json.load(sys.stdin).get('data',[])]"
q() { printf -- "-- %-45s " "$1"; curl -s -m 180 "${H[@]}" "$BASE/chat/completions" -d "{\"model\":\"$CHAT\",\"messages\":[{\"role\":\"user\",\"content\":\"17 x 23 kac eder? Yalniz sayiyi yaz.\"}],\"max_tokens\":4000,$2}" | python3 -c "import sys,json; d=json.load(sys.stdin); print('HATA:', d['error']['message'][:150]) if 'error' in d else print('ok, dusunme token:', d['usage'].get('completion_tokens_details',{}).get('reasoning_tokens'), '| cevap:', (d['choices'][0]['message']['content'] or '').strip()[:20])"; }
q "ust duzey low"              '"reasoning_effort":"low"'
q "ust duzey high"             '"reasoning_effort":"high"'
q "kwargs icinde medium"       '"chat_template_kwargs":{"reasoning_effort":"medium"}'
q "kwargs icinde 50"           '"chat_template_kwargs":{"reasoning_effort":50}'
q "kwargs icinde low"          '"chat_template_kwargs":{"reasoning_effort":"low"}'
q "hicbiri (varsayilan)"       '"temperature":0'
