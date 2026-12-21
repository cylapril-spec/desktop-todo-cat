#!/bin/zsh
# 可选：从 assets/bundles.js 还原出二进制资源文件。
# 仓库本身以纯文本发布，介绍页在浏览器端直接解码，通常不需要执行此脚本。
set -euo pipefail
cd "$(dirname "$0")"

python3 - <<'PY'
import base64, re
from pathlib import Path

src = Path('assets/bundles.js').read_text()
def grab(key):
    m = re.search(r'%s:\s*"([A-Za-z0-9+/=]+)"' % key, src)
    if not m:
        raise SystemExit('missing bundle: ' + key)
    return base64.b64decode(m.group(1))

targets = {
    'panel': 'assets/app-panel.png',
    'app':   'assets/WorkBuddyTodo.zip',
    'skill': 'skills/desktop-todo-cat.zip',
}
for key, path in targets.items():
    p = Path(path)
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(grab(key))
    print('restored', path, p.stat().st_size, 'bytes')
PY
