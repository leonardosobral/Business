-- Dados do Business. Correção editorial de uma única edição e seus dois percursos.
-- Regulamento, itens 2, 3, 8 e 9, consultado em 31/12/2026.
-- https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/88027/31de4b3bd8974b79bee7056925065f7f639319925754901210.pdf
-- Conferir o estado anterior antes da edição. Conservar o original importado e os IDs.
DO $canoinhas$
DECLARE
    ev public.tb_evento_corridas%ROWTYPE;
    half public.tb_evento_corridas_percursos%ROWTYPE;
    short_run public.tb_evento_corridas_percursos%ROWTYPE;
BEGIN
    SET LOCAL lock_timeout = '3s';
    SELECT * INTO STRICT ev FROM public.tb_evento_corridas
        WHERE id_evento = 51755 AND tag = '2027-2-meia-maratona-de-canoinhas'
          AND data_inicial = DATE '2027-01-24' AND data_final = DATE '2027-01-24' FOR UPDATE;
    SELECT * INTO STRICT half FROM public.tb_evento_corridas_percursos
        WHERE id_evento = 51755 AND id_evento_percurso = 73419 AND percurso_evento = 21
          AND unidade_de_medida = 'km' AND data_percurso = DATE '2027-01-24' FOR UPDATE;
    SELECT * INTO STRICT short_run FROM public.tb_evento_corridas_percursos
        WHERE id_evento = 51755 AND id_evento_percurso = 73420 AND percurso_evento = 5
          AND unidade_de_medida = 'km' AND data_percurso = DATE '2027-01-24' FOR UPDATE;

    IF ev.url_regulamento IS NOT DISTINCT FROM 'https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/88027/f8c7e4c58dba41a183ac3e9065447943639216310406388186.pdf'
         AND md5(ev.descricao) = '5ff7fe5d2edbef370cba5f3ac7ae7db6'
         AND half.hora_largada IS NOT DISTINCT FROM NULL::time AND half.percurso_bloqueado IS false
         AND short_run.hora_largada IS NOT DISTINCT FROM NULL::time AND short_run.percurso_bloqueado IS false THEN
        RETURN;
    END IF;
    IF (ev.url_regulamento IS NOT DISTINCT FROM 'https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/88027/31de4b3bd8974b79bee7056925065f7f639319925754901210.pdf'
         AND md5(ev.descricao) = '1993d13f8a099540799baed662156bfe'
         AND half.hora_largada IS NOT DISTINCT FROM TIME '06:00:00' AND half.percurso_bloqueado IS true
         AND short_run.hora_largada IS NOT DISTINCT FROM TIME '05:55:00' AND short_run.percurso_bloqueado IS true) IS NOT TRUE THEN
        RAISE EXCEPTION 'Canoinhas mudou desde a conferência. Revise antes de gravar.';
    END IF;
    UPDATE public.tb_evento_corridas
       SET url_regulamento = 'https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/88027/f8c7e4c58dba41a183ac3e9065447943639216310406388186.pdf',
           descricao = 'Data&#x3a; 13 de dezembro de 2026 &#x28;domingo&#x29;<br>Local da largada&#x3a; Esta&ccedil;&atilde;o Ferrovi&aacute;ria de Marc&iacute;lio Dias &ndash; Canoinhas&#x2f;SC<br>Hor&aacute;rio da largada&#x3a; 6h00<br><br>A 2&ordf; Meia Maratona de Canoinhas &eacute; uma corrida de rua que oferece percursos de 21 km e 5 km, proporcionando aos participantes uma experi&ecirc;ncia em meio &agrave;s paisagens naturais e pontos hist&oacute;ricos da cidade.<br><br>Informa&ccedil;&otilde;es gerais&#x3a;<br>- Modalidades&#x3a; 21 km e 5 km<br>- Vagas limitadas&#x3a; 450 atletas<br>- Categorias&#x3a; Geral e Faixa Et&aacute;ria<br>- Organiza&ccedil;&atilde;o&#x3a; Nikki Sports<br>- Apoio&#x3a; Funda&ccedil;&atilde;o Municipal de Esportes, Funda&ccedil;&atilde;o de Cultura e Turismo e 3&ordm; BPM&#x2f;SC<br><br>Per&iacute;odo de inscri&ccedil;&otilde;es&#x3a; 01&#x2f;09 a 06&#x2f;12&#x2f;2026 ou at&eacute; o preenchimento das vagas.<br>Inscri&ccedil;&otilde;es online&#x3a; Ticket Sports<br>Descontos&#x3a;<br>- Idosos &#x28;60&#x2b;&#x29;&#x3a; 50&#x25; de desconto no Kit Simples<br>- Pessoas com Defici&ecirc;ncia &#x28;PCD&#x29;&#x3a; 50&#x25; de desconto no Kit Simples<br>- Atleta-guia de PCD&#x3a; isen&ccedil;&atilde;o da taxa de inscri&ccedil;&atilde;o<br>- Maratoninha Kids&#x3a; R&#x24; 50,00<br><br>Retirada de Kit<br>A entrega do Kit Atleta ser&aacute; feita nas datas e locais abaixo&#x3a;<br>- Brazuca Esportes<br>  Rua Vidal Ramos, 907 &ndash; Centro &ndash; Canoinhas&#x2f;SC<br>  10&#x2f;12 &ndash; das 9h &agrave;s 17h<br>  11&#x2f;12 &ndash; das 9h &agrave;s 17h<br>  12&#x2f;12 &ndash; das 9h &agrave;s 12h<br>- Pr&eacute;-largada &ndash; Esta&ccedil;&atilde;o Ferrovi&aacute;ria de Marc&iacute;lio Dias<br>  13&#x2f;12 &ndash; das 5h &agrave;s 6h<br><br>Documentos obrigat&oacute;rios para retirada do kit&#x3a;<br>- Documento oficial com foto<br>- Comprovante de inscri&ccedil;&atilde;o<br>- Termo de Responsabilidade<br><br>Se a retirada for feita por terceiros, &eacute; necess&aacute;rio apresentar&#x3a;<br>- Autoriza&ccedil;&atilde;o para retirada por terceiros<br>- C&oacute;pia do documento oficial com foto do atleta inscrito<br>- Comprovante de inscri&ccedil;&atilde;o do atleta<br><br>Informa&ccedil;&otilde;es importantes&#x3a;<br>- O kit entregue ser&aacute; o escolhido no momento da inscri&ccedil;&atilde;o, n&atilde;o ser&atilde;o feitas trocas de kit ou camiseta.<br>- A doa&ccedil;&atilde;o de 1 caixa de leite ou 1 alimento n&atilde;o perec&iacute;vel &eacute; opcional e ser&aacute; destinada a uma institui&ccedil;&atilde;o beneficente de Canoinhas&#x2f;SC.<br>- N&atilde;o haver&aacute; entrega de kits ap&oacute;s o encerramento do evento. Organize-se para retirar dentro das datas e hor&aacute;rios informados.<br><br>Dist&acirc;ncias&#x3a;<br>- 21 km<br>- 5 km<br><br>Hidrata&ccedil;&atilde;o &#x28;21 km&#x29;&#x3a;<br>- 2,5 km<br>- 5 km<br>- 7,5 km<br>- 10,5 km<br>- 12 km<br>- 14,5 km<br>- 16,5 km<br>- 18 km<br>- 20,5 km<br><br>O percurso passa por paisagens naturais, pontos tur&iacute;sticos e ruas hist&oacute;ricas de Canoinhas, oferecendo uma corrida r&aacute;pida, plana e agrad&aacute;vel. Os atletas s&atilde;o respons&aacute;veis por conhecer previamente o trajeto oficial.<br><br>Categorias e premia&ccedil;&atilde;o&#x3a;<br>- Categoria Geral&#x3a; 1&ordm; ao 5&ordm; lugar &#x28;Masculino e Feminino&#x29;<br>- Categoria Faixa Et&aacute;ria&#x3a; 1&ordm; ao 3&ordm; lugar em cada faixa et&aacute;ria<br>- Categoria PCD&#x3a; 1&ordm; ao 3&ordm; lugar &#x28;21 km e 5 km&#x29;<br>- Todos os atletas que conclu&iacute;rem a prova receber&atilde;o medalha de participa&ccedil;&atilde;o<br>- O atleta premiado na Categoria Geral n&atilde;o acumula premia&ccedil;&atilde;o na Faixa Et&aacute;ria<br>- A premia&ccedil;&atilde;o ser&aacute; realizada somente durante a cerim&ocirc;nia oficial<br><br>Clique Aqui e acesse o Regulamento Completo.'
     WHERE id_evento = ev.id_evento;
    UPDATE public.tb_evento_corridas_percursos
       SET hora_largada = CASE id_evento_percurso WHEN 73419 THEN NULL::time ELSE NULL::time END,
           percurso_bloqueado = false
     WHERE id_evento = ev.id_evento AND id_evento_percurso IN (73419,73420);

    SELECT * INTO STRICT ev FROM public.tb_evento_corridas WHERE id_evento = 51755;
    SELECT * INTO STRICT half FROM public.tb_evento_corridas_percursos WHERE id_evento = 51755 AND id_evento_percurso = 73419;
    SELECT * INTO STRICT short_run FROM public.tb_evento_corridas_percursos WHERE id_evento = 51755 AND id_evento_percurso = 73420;
    IF (ev.url_regulamento IS NOT DISTINCT FROM 'https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/88027/f8c7e4c58dba41a183ac3e9065447943639216310406388186.pdf'
         AND md5(ev.descricao) = '5ff7fe5d2edbef370cba5f3ac7ae7db6'
         AND half.hora_largada IS NOT DISTINCT FROM NULL::time AND half.percurso_bloqueado IS false
         AND short_run.hora_largada IS NOT DISTINCT FROM NULL::time AND short_run.percurso_bloqueado IS false) IS NOT TRUE THEN
        RAISE EXCEPTION 'Correção incompleta. Abortando a alteração.';
    END IF;
END
$canoinhas$;
