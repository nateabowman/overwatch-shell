#!/usr/bin/env python3
"""Syntax-only lint; runtime compilation/rendering is tested separately."""
import subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[1]
files=sorted((root/'shell').rglob('*.qml'))
result=subprocess.run(['/usr/lib/qt6/bin/qmllint','-I','/usr/lib/qt6/qml',*[str(p) for p in files]],capture_output=True,text=True)
syntax=[line for line in (result.stdout+result.stderr).splitlines() if '[syntax]' in line]
if syntax:raise SystemExit('\n'.join(syntax))
print(f'PASS: {len(files)} QML files parsed; qs.* imports and panel backends are verified by runtime/live checks, not lint.')
