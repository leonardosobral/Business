from pathlib import Path
from reportlab.graphics.barcode.qrencoder import QRCode,QRErrorCorrectLevel
q=QRCode(None,QRErrorCorrectLevel.M)
q.addData('https://business.roadrunners.run/estudos/?produto=colecao-2027')
q.make()
dim=len(q.modules)+8
path=''.join(f'M{x+4} {y+4}h1v1h-1z' for y,row in enumerate(q.modules) for x,b in enumerate(row) if b)
Path('estudos/colecao/colecao.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {dim} {dim}" width="256" height="256" shape-rendering="crispEdges"><rect width="100%" height="100%" fill="white"/><path fill="black" d="{path}"/></svg>\n')
