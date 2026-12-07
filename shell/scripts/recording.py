#!/usr/bin/env python3
"""Prepare an explicit recorder target, then own the recorder process directly."""
import os
from pathlib import Path
import re
import sys


def arguments(output, monitor):
    path = Path(output)
    if not path.is_absolute() or path.suffix != '.mp4': raise ValueError('Recording output must be an absolute .mp4 path')
    if not re.fullmatch(r'[A-Za-z0-9_.:-]+',monitor): raise ValueError('Invalid monitor')
    if path.exists(): raise ValueError('Recording output already exists')
    path.parent.mkdir(parents=True,exist_ok=True)
    return ['wf-recorder','-o',monitor,'-f',str(path)]


if __name__=='__main__':
    try:
        command = arguments(sys.argv[1],sys.argv[2])
        os.execvp(command[0],command)
    except (OSError,ValueError,IndexError) as error:
        print(str(error),file=sys.stderr); raise SystemExit(1)
