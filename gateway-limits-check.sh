#!/usr/bin/env bash
BASE="https://ADRES/v1"; KEY="..."
DS="DeepSeek-V4.1-Flash-1214"; QW="Qwen3.8-Flash-Next-FP8"; EMB="Qwen3-Embedding-8B"
H=(-H "Content-Type: application/json" -H "Authorization: Bearer $KEY")
exec > >(tee sonuc4.txt) 2>&1
IMG="iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
ozet() { python3 -c "
import json,sys
t=open('b.txt',encoding='utf-8',errors='replace').read()
try: d=json.loads(t)
except ValueError: print('   JSON degil:', t[:250].replace(chr(10),' ')); sys.exit()
if 'choices' in d:
    m=d['choices'][0]['message']; u=d.get('usage',{})
    print('   cevap:', (m.get('content') or '')[:60].replace(chr(10),' '), '| dusunme:', (u.get('completion_tokens_details') or {}).get('reasoning_tokens'), '| bitis:', d['choices'][0].get('finish_reason'), '| cikti token:', u.get('completion_tokens'))
elif 'data' in d: print('   ok, embedding')
else: print('  ', t[:250])"; }
c() { printf -- "-- %-34s " "$1"; curl -s -m 900 -o b.txt -w "HTTP %{http_code}  %{time_total}s\n" "${H[@]}" "$BASE$2" -d "$3"; ozet; }
chat() { echo "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"17 x 23 kac eder? Yalniz sayiyi yaz.\"}],\"max_tokens\":3000,$2}"; }
buyuk() { python3 -c "
import base64,os,json,sys
json.dump({'model':'$QW','messages':[{'role':'user','content':[{'type':'text','text':'Ne goruyorsun?'},{'type':'image_url','image_url':{'url':'data:image/png;base64,'+base64.b64encode(os.urandom(int(sys.argv[1]))).decode()}}]}],'max_tokens':5},open(sys.argv[2],'w'))" "$1" "$2"; }
bekle() { echo; echo "(65 sn bekleniyor: $1)"; sleep 65; }

echo "== A) Qwen3.8 (inceleme modeli)"; date +%T
c "Qwen3.8 + reasoning_effort medium" /chat/completions "$(chat $QW '"reasoning_effort":"medium"')"
c "Qwen3.8 + dusunme kapali"          /chat/completions "$(chat $QW '"chat_template_kwargs":{"enable_thinking":false}')"
c "Qwen3.8 alan yok"                  /chat/completions "$(chat $QW '"temperature":0')"
c "Qwen3.8 kucuk resim"               /chat/completions "{\"model\":\"$QW\",\"messages\":[{\"role\":\"user\",\"content\":[{\"type\":\"text\",\"text\":\"Bu resimde ne renk var?\"},{\"type\":\"image_url\",\"image_url\":{\"url\":\"data:image/png;base64,$IMG\"}}]}],\"max_tokens\":30,\"chat_template_kwargs\":{\"enable_thinking\":false}}"
echo "== B) Buyuk istek (413 = gecit siniri; 400 'resim cozulemedi' = gecit gecirdi)"
buyuk 4000000 b4.json;  c "~5 MB istek"  /chat/completions @b4.json
buyuk 15000000 b15.json; c "~20 MB istek" /chat/completions @b15.json
rm -f b4.json b15.json

bekle "uzun cevap ve ayni anda istek"
echo "== C) Uzun cevap suresi (504/kesilme = gecit zaman asimi)"; date +%T
c "DeepSeek uzun cevap, high" /chat/completions "{\"model\":\"$DS\",\"messages\":[{\"role\":\"user\",\"content\":\"1'den 300'e kadar her sayiyi ve karesini alt alta yaz.\"}],\"max_tokens\":12000,\"reasoning_effort\":\"high\"}"
echo "== D) Ayni anda 4 istek"
for i in 1 2 3 4; do curl -s -m 300 -o /dev/null -w "   paralel $i: HTTP %{http_code} %{time_total}s\n" "${H[@]}" "$BASE/chat/completions" -d "$(chat $DS '"chat_template_kwargs":{"enable_thinking":false}')" & done; wait

bekle "sayac ortak mi"
echo "== E) 8 embedding, sonra 1 sohbet (sohbet 429 ise sayac ortak)"; date +%T
for i in $(seq 1 8); do curl -s -m 60 -o /dev/null -w "   embed $i: HTTP %{http_code}\n" "${H[@]}" "$BASE/embeddings" -d "{\"model\":\"$EMB\",\"input\":[\"deneme $i\"]}"; done
c "sohbet (9. istek)" /chat/completions "$(chat $DS '"chat_template_kwargs":{"enable_thinking":false}')"

echo "== F) Hak ne zaman yenileniyor? (5 sn arayla tek istek)"; t0=$(date +%s)
while :; do
  s=$(curl -s -m 60 -D - -o /dev/null "${H[@]}" "$BASE/chat/completions" -d "$(chat $DS '"chat_template_kwargs":{"enable_thinking":false},"max_tokens":1')" | grep -i "^HTTP\|remaining\|ratelimit-reset\|retry-after" | tr -d '\r' | tr '\n' ' ')
  echo "   +$(( $(date +%s)-t0 ))s  $s"; echo "$s" | grep -q " 200" && break; [ $(( $(date +%s)-t0 )) -gt 130 ] && echo "   130 sn'de acilmadi" && break; sleep 5
done
date +%T; rm -f b.txt
