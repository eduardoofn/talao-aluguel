"""Ajusta a pasta android/ gerada pelo `flutter create` (roda no GitHub Actions)."""
import pathlib
import re
import shutil
import sys

raiz = pathlib.Path(__file__).resolve().parent.parent
manifest = raiz / 'android/app/src/main/AndroidManifest.xml'
if not manifest.exists():
    sys.exit('AndroidManifest.xml não encontrado — o flutter create rodou?')

xml = manifest.read_text(encoding='utf-8')

# 1) Internet (o template só libera no modo debug)
if 'android.permission.INTERNET' not in xml:
    xml = xml.replace('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)

# 2) Nome que aparece embaixo do ícone
xml = re.sub(r'android:label="[^"]*"', 'android:label="Talão de Aluguel"', xml, count=1)
manifest.write_text(xml, encoding='utf-8')

# 3) Ícone
origem = raiz / 'android-extra/res'
destino = raiz / 'android/app/src/main/res'
for pasta in origem.iterdir():
    alvo = destino / pasta.name
    alvo.mkdir(parents=True, exist_ok=True)
    for f in pasta.iterdir():
        shutil.copy2(f, alvo / f.name)

print('android/ ajustado:', manifest)
