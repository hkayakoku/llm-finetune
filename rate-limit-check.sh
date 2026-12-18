#!/usr/bin/env bash
BASE="https://ADRES/v1"; KEY="..."; CHAT="DeepSeek-V4.1-Flash-1214"
for i in $(seq 1 10); do echo "== $i"; curl -s -m 60 -D - -o body.txt -H "Authorization: Bearer $KEY" -H "Content-Type: application/json" "$BASE/chat/completions" -d "{\"model\":\"$CHAT\",\"messages\":[{\"role\":\"user\",\"content\":\"1\"}],\"max_tokens\":1,\"chat_template_kwargs\":{\"enable_thinking\":false}}" | grep -i "^HTTP\|ratelimit\|retry-after"; grep -q '"choices"' body.txt || head -c 400 body.txt; echo; done
