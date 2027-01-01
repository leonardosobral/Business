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

    IF ev.url_regulamento IS NOT DISTINCT FROM 'https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/88027/31de4b3bd8974b79bee7056925065f7f639319925754901210.pdf'
         AND md5(ev.descricao) = '1993d13f8a099540799baed662156bfe'
         AND half.hora_largada IS NOT DISTINCT FROM TIME '06:00:00' AND half.percurso_bloqueado IS true
         AND short_run.hora_largada IS NOT DISTINCT FROM TIME '05:55:00' AND short_run.percurso_bloqueado IS true THEN
        RETURN;
    END IF;
    IF (ev.url_regulamento IS NOT DISTINCT FROM 'https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/88027/f8c7e4c58dba41a183ac3e9065447943639216310406388186.pdf'
         AND md5(ev.descricao) = '5ff7fe5d2edbef370cba5f3ac7ae7db6'
         AND half.hora_largada IS NOT DISTINCT FROM NULL::time AND half.percurso_bloqueado IS false
         AND short_run.hora_largada IS NOT DISTINCT FROM NULL::time AND short_run.percurso_bloqueado IS false) IS NOT TRUE THEN
        RAISE EXCEPTION 'Canoinhas mudou desde a conferência. Revise antes de gravar.';
    END IF;
    UPDATE public.tb_evento_corridas
       SET url_regulamento = 'https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/88027/31de4b3bd8974b79bee7056925065f7f639319925754901210.pdf',
           descricao = 'A 2ª Meia Maratona de Canoinhas acontece no domingo, 24 de janeiro de 2027. A concentração, a largada e a chegada são na Estação Ferroviária de Marcílio Dias, em Canoinhas (SC). A Nikki Sports organiza as corridas de rua de 5 km e 21 km e a Prova Kids.<br><br>Largadas em 24/01/2027<br>05:50 · Atletas com deficiência (PcD)<br>05:55 · 5 km, com término previsto até 6h55<br>06:00 · 21 km, com término previsto até 9h<br>A Prova Kids é recreativa, para crianças de até 13 anos, após as corridas principais. Confirme o horário com a organização.<br><br>Inscrições<br>Inscreva-se pela Ticket Sports até 17 de janeiro de 2027 ou até o preenchimento das 450 vagas, incluindo até 50 para a Prova Kids. Confira na plataforma o lote, as taxas e os documentos para os descontos de 50% no kit simples para pessoas com 60 anos ou mais e pessoas com deficiência.<br><br>Retirada do kit<br>Nos dias 22 e 23 de janeiro, das 9h às 17h, na Brazuca Esportes, Rua Vidal Ramos, 907, Centro, Canoinhas.<br>No domingo, 24 de janeiro, a entrega começa às 5h na Estação Ferroviária de Marcílio Dias. Se for retirar no dia da prova, confirme o horário limite com a organização.<br>Leve documento oficial com foto e comprovante de inscrição. Menores precisam também da autorização do responsável legal. Para retirar o kit de outro atleta, apresente autorização assinada, cópia do documento do titular e comprovante de inscrição, conforme o anexo II do regulamento.<br><br>Percurso e premiação<br>Nos 21 km, o trajeto passa por praças e casarões históricos de Canoinhas. Há previsão de hidratação na largada e na chegada e nos quilômetros 2,5, 5, 7,5, 10,5, 12, 14,5, 16,5, 18 e 20,5.<br>Quem concluir a prova principal recebe medalha. Nos 5 km e nos 21 km haverá troféus para os cinco primeiros da classificação geral e os três primeiros de cada faixa etária e da categoria PcD, no feminino e no masculino. O prêmio geral não se acumula com o de faixa etária.<br><br>Consulte o regulamento oficial para conhecer os percursos, as condições de participação e o cronograma completo.'
     WHERE id_evento = ev.id_evento;
    UPDATE public.tb_evento_corridas_percursos
       SET hora_largada = CASE id_evento_percurso WHEN 73419 THEN TIME '06:00:00' ELSE TIME '05:55:00' END,
           percurso_bloqueado = true
     WHERE id_evento = ev.id_evento AND id_evento_percurso IN (73419,73420);

    SELECT * INTO STRICT ev FROM public.tb_evento_corridas WHERE id_evento = 51755;
    SELECT * INTO STRICT half FROM public.tb_evento_corridas_percursos WHERE id_evento = 51755 AND id_evento_percurso = 73419;
    SELECT * INTO STRICT short_run FROM public.tb_evento_corridas_percursos WHERE id_evento = 51755 AND id_evento_percurso = 73420;
    IF (ev.url_regulamento IS NOT DISTINCT FROM 'https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/88027/31de4b3bd8974b79bee7056925065f7f639319925754901210.pdf'
         AND md5(ev.descricao) = '1993d13f8a099540799baed662156bfe'
         AND half.hora_largada IS NOT DISTINCT FROM TIME '06:00:00' AND half.percurso_bloqueado IS true
         AND short_run.hora_largada IS NOT DISTINCT FROM TIME '05:55:00' AND short_run.percurso_bloqueado IS true) IS NOT TRUE THEN
        RAISE EXCEPTION 'Correção incompleta. Abortando a alteração.';
    END IF;
END
$canoinhas$;
