#!/usr/bin/env python3
"""Supply Quickshell's qs.* virtual imports to qmllint, preserving diagnostics."""
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[1]


def main():
    executable='/usr/lib/qt6/bin/qmllint' if Path('/usr/lib/qt6/bin/qmllint').is_file() else shutil.which('qmllint')
    with tempfile.TemporaryDirectory(prefix='overwatch-qmllint-') as folder:
        imports=Path(folder)
        for section in ('core','services'):
            directory=imports/'qs'/section; directory.mkdir(parents=True)
            lines=['module qs.'+section]
            for source in (ROOT/'shell'/section).glob('*.qml'):
                shutil.copy(source,directory/source.name)
                singleton='singleton ' if 'pragma Singleton' in source.read_text() else ''
                lines.append(singleton+source.stem+' 1.0 '+source.name)
            for source in (ROOT/'shell'/section).glob('*.js'): shutil.copy(source,directory/source.name)
            (directory/'qmldir').write_text('\n'.join(lines)+'\n')
        paths=[str(imports/'qs'/path.parent.name/path.name) if path.parent.name in ('core','services') else str(path) for path in (ROOT/'shell').rglob('*.qml')]
        command=[executable,'-I',str(imports),'-I','/usr/lib/qt6/qml','--unqualified','disable','--unused-imports','disable',
                 '--signal-handler-parameters','disable',*paths]
        result=subprocess.run(command,capture_output=True,text=True)
        report=result.stdout+result.stderr
        (ROOT/'tests/qmllint.log').write_text(report)
        # Quickshell marks Singleton and PanelWindow uncreatable in metadata;
        # qs synthesizes them. Those static-tool limitations are documented.
        print('qmllint exit:',result.returncode,'report: tests/qmllint.log')
        print(report[:6000])
        if result.returncode: raise SystemExit(result.returncode)


if __name__=='__main__': main()
