#!/usr/bin/env python3
from datetime import datetime
import json
import sys
from zoneinfo import ZoneInfo
try:
    zones=json.loads(sys.argv[1])
    if not isinstance(zones,list) or len(zones)>8: raise ValueError('At most eight world clocks')
    print(json.dumps([{'zone':zone,'time':datetime.now(ZoneInfo(zone)).strftime('%a %H:%M')} for zone in zones]))
except (ValueError,KeyError) as error: print('[]')
