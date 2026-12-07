#!/bin/bash
# Pod acilinca ARKA PLANDA calisir: kodu indirir, kurulumu yapar, paneli baslatir.
# Gereken ortam degiskenleri (RunPod sablonunda tanimli): KOD_URL, PANEL_SIFRE
# Log: /tmp/bootstrap.log
exec >> /tmp/bootstrap.log 2>&1
echo "=== bootstrap basladi: $(date)"
unset HF_TOKEN HUGGING_FACE_HUB_TOKEN        # sablondaki sahte 'token_here' degerini sil
[ -n "$KOD_URL" ] || { echo "HATA: KOD_URL tanimli degil"; exit 1; }
PY=$(command -v python3 || command -v python)

for i in $(seq 1 30); do                     # kodu indir (agi bekleyerek)
  curl -fsSL "$KOD_URL" -o /proje.zip && break
  echo "indirilemedi, tekrar ($i)"; sleep 5
done
[ -s /proje.zip ] || { echo "HATA: kod indirilemedi: $KOD_URL"; exit 1; }
rm -rf /proje; $PY -m zipfile -e /proje.zip /proje || { echo "HATA: zip acilamadi"; exit 1; }
cd /proje || exit 1

# Sablon Wan modellerini kendisi indiriyor: en fazla 30 dk bekle
cat > /tmp/say.py <<'PY'
import json, urllib.request
try:
    d = json.load(urllib.request.urlopen("http://127.0.0.1:8188/object_info/UNETLoader", timeout=10))
    print(len(d["UNETLoader"]["input"]["required"]["unet_name"][0]))
except Exception:
    print(0)
PY
N=0
for i in $(seq 1 180); do
  N=$($PY /tmp/say.py); [ "$N" -ge 2 ] 2>/dev/null && break
  [ $((i % 6)) -eq 0 ] && echo "Wan bekleniyor... $((i/6)). dk"; sleep 10
done
if [ "$N" -ge 2 ] 2>/dev/null; then BAYRAK="--wan-atla"; echo "Wan sablondan geldi"; else BAYRAK=""; echo "Wan gelmedi, betik indirecek"; fi

export PANEL_SIFRE
bash kurulum_pod.sh $BAYRAK --vace --moss --panel
echo "=== bootstrap bitti: $(date)"
