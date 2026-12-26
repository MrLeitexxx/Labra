"""Puts the licences of PDFium, and of everything in it, into the app:
python tool/pdfium_licences.py

Run it after each update of the package pdfium_dart, which chooses the version
of PDFium. Its `pdfiumRelease` is the version to write below."""
import io
import tarfile
import urllib.request
from pathlib import Path

RELEASE = 'chromium/8125'
# The build for Android contains everything that the one for Windows does.
URL = ('https://github.com/bblanchon/pdfium-binaries/releases/download/'
       f'{RELEASE.replace("/", "%2F")}/pdfium-android-arm64.tgz')
OUT = Path(__file__).parent.parent / 'app/assets/PDFIUM_LICENSES.txt'
# The same line as in app/lib/main.dart.
NEXT = '======== next ========'
NAMES = {
    'abseil': 'Abseil', 'agg23': 'Anti-Grain Geometry 2.3', 'catapult': 'Catapult',
    'dragonbox-Apache2-LLVM': 'Dragonbox (Apache License)',
    'dragonbox-Boost': 'Dragonbox (Boost Software License)', 'freetype': 'FreeType',
    'harfbuzz': 'HarfBuzz', 'highway': 'Highway', 'icu': 'ICU', 'lcms': 'Little CMS',
    'libjpeg_turbo.ijg': 'libjpeg-turbo (IJG)', 'libjpeg_turbo.md': 'libjpeg-turbo',
    'libopenjpeg': 'OpenJPEG', 'llvm-libc': 'LLVM libc', 'pdfium': 'PDFium',
}


def text_of(data):
    try:
        text = data.decode('utf-8-sig')
    except UnicodeDecodeError:
        text = data.decode('latin-1')
    return text.replace('\r\n', '\n').strip()


found = {}
with urllib.request.urlopen(URL) as answer:
    archive = tarfile.open(fileobj=io.BytesIO(answer.read()), mode='r:gz')
for member in archive:
    path = Path(member.name)
    if member.isfile() and (path.parent.name == 'licenses' or path.name == 'LICENSE'):
        found[path.name.removesuffix('.txt')] = text_of(archive.extractfile(member).read())
build = found.pop('LICENSE').split('\nThis package also includes')[0].strip()
assert 'pdfium' in found and not any(NEXT in text for text in found.values())
names = sorted(found, key=lambda name: (name != 'pdfium', name.lower()))
parts = [f'{NAMES.get(name, name)}\n\n{found[name]}' for name in names]
parts.append(f'pdfium-binaries, which built PDFium {RELEASE}\n\n{build}')
OUT.write_text(f'\n\n{NEXT}\n\n'.join(parts) + '\n', 'utf-8', newline='\n')
print(f'{len(parts)} licences in {OUT}')
