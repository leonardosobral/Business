from install import *
from comum import query
file=Q/'registro.md'
current=query("SELECT jsonb_build_object('content',content,'v',version) AS payload FROM estudo.notebook_cells WHERE id=478 AND notebook_id=70 AND NOT archived AND source_key='nota-mnt-2026-registro'".replace(" AS payload","::text AS payload"))
assert current['v']==3 and current['content']==file.read_text().strip()
addition="""### Confidencialidade · detalhes e exportações

O serviço do Business protege campos textuais dos diagnósticos quando detecta indícios de e-mail, telefone, documento ou parâmetros de acesso em links. A indicação **[dado protegido]** substitui o campo inteiro. Um valor oculto ainda pode exigir correção no cadastro. O cálculo usa os dados originais.

A proteção atua na gravação das novas execuções da seção e na leitura do histórico pelo serviço, inclusive nas exportações. Os congelamentos anteriores continuam preservados no banco. A máscara é preventiva e pode ocultar textos válidos ou deixar passar formatos incomuns. Manter o acesso administrativo restrito e compartilhar apenas os totais agregados. A execução 388 conferiu a gravação protegida contra a 380, com os mesmos indicadores.

"""
new=current['content'].replace("### Idades · primeira fila",addition+"### Idades · primeira fila")
out=cf(cfg(dict(old=current['content'],newtxt=new))+'''
svc=new estudo.includes.StudyNotebook().init();
transaction {
 c=queryExecute("SELECT id,content FROM estudo.notebook_cells WHERE id=478 AND version=3 AND notebook_id=70 AND NOT archived AND source_key='nota-mnt-2026-registro' AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{},{datasource='runner_dba'});
 if(!c.recordCount || compare(c.content[1],cfg.old)!=0)throw(message="Registro alterado.");
 rec=svc.saveCell(478,3,"markdown","markdown",cfg.newtxt,139);
 if(rec.version!=4 || compare(rec.content,cfg.newtxt)!=0)throw(message="Conferir revisão.");
 report={"id":rec.id,"v":rec.version};
}''')
file.write_text(new+'\n')
print(out)
