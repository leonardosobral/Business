from ops import *
from comum import query
data=query((W/'age-test.sql').read_text())
print(data)
(W/'age-probe.json').write_text(json.dumps(data))
