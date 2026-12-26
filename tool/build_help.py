"""Makes help.html of the website from the help in the app:
python tool/build_help.py <folder of the website>"""
import html
import json
import re
import sys
from pathlib import Path

APP = Path(__file__).parent.parent / 'app/lib'
TEXTS = json.loads((APP / 'l10n/app_en.arb').read_text('utf-8'))
SCREEN = (APP / 'screens/help_screen.dart').read_text('utf-8')
# The same topics and shortcuts, in the same order, as in the app.
TOPICS = re.findall(r'\(Icons\.\w+, texts\.(\w+), texts\.(\w+Text)\)', SCREEN)
KEYS = re.findall(r"^ +\((?:'([^']+)'|texts\.(\w+)), texts\.(\w+)\),$", SCREEN, re.M)
assert len(TOPICS) >= 13 and len(KEYS) >= 23, (len(TOPICS), len(KEYS))


def text(key):
    return html.escape(TEXTS[key], quote=False)


def topic(title, content):
    parts = ''.join(f'\n  <p>{part}</p>' for part in text(content).split('\n'))
    return f'  <h2>{text(title)}</h2>{parts}'


topics = '\n\n'.join(topic(*names) for names in TOPICS)
keys = '\n'.join(
    f'    <tr><td>{html.escape(key) if key else text(name)}</td><td>{text(meaning)}</td></tr>'
    for key, name, meaning in KEYS)
(Path(sys.argv[1]) / 'help.html').write_text(f'''<!DOCTYPE html>
<!-- Made by tool/build_help.py in the Labra repository. Don't edit it. -->
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Help: Labra</title>
<meta name="description" content="How to open a cross stitch chart in Labra, find your stitches and mark what is done.">
<link rel="icon" href="icon.png">
<link rel="stylesheet" href="style.css">
</head>
<body>
<main>
  <p><a href="index.html">Labra</a></p>
  <h1>Help</h1>
  <p>The same help is in the app, behind the question mark on the first screen. There you can also open a sample pattern to practise on.</p>

{topics}

  <h2>{text('helpKeys')}</h2>
  <table>
    <tr><th>Keys</th><th>What they do</th></tr>
{keys}
  </table>

  <h2 id="problem">Report a problem</h2>
  <p>Write to <a href="mailto:foilfolioapp@gmail.com?subject=Labra">foilfolioapp@gmail.com</a>, or <a href="https://github.com/MrLeitexxx/Labra/issues">open an issue on GitHub</a>, which everyone can read. Please say:</p>
  <ul>
    <li>what you did, what happened, and what you expected,</li>
    <li>the version of Labra, which is under “About Labra”,</li>
    <li>whether you use Windows or Android, and which program made the chart.</li>
  </ul>
  <p>A picture of the screen helps. Please don’t send or upload patterns that you bought. The name of the pattern and its designer is enough.</p>
</main>
<footer>
  <p><a href="index.html">Home page</a> · <a href="privacy.html">Privacy policy</a></p>
</footer>
</body>
</html>
''', 'utf-8', newline='\n')
print(f'{len(TOPICS)} topics and {len(KEYS)} shortcuts')
