"""Run isolated house_funnel.sql fixtures without connecting to any existing database."""
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import tempfile

root = Path(__file__).resolve().parents[2]
sql = (root / 'portal/banners/queries/house_funnel.sql').read_text()
environment = {'PATH': os.environ['PATH'], 'LC_ALL': 'C'}
campaign = '00000000-0000-4000-8000-000000000123'
def execute(args, text=''):
    return subprocess.run(args, check=True, input=text, text=True, stdout=subprocess.PIPE,
                          env=environment, timeout=40).stdout.strip()

def terminate(signum, frame):
    raise SystemExit(128 + signum)

for sig in [signal.SIGHUP, signal.SIGTERM, signal.SIGINT]:
    signal.signal(sig, terminate)

def receipt(i, event='CLICK', when='2026-12-13 12:00-03', account=1, model='HOUSE', creative=1):
    return f"INSERT INTO ads.events VALUES(md5('{i}')::uuid,md5('piece{creative}')::uuid,'{campaign}',{account},'{model}','BANNER','{event}',true,'{when}');"

def interaction(i,session,mark,staff=False,environment='prod',page=14,path='/'):
    when='2026-12-13 12:00:01-03'
    key=f"'ad_render:'||md5('{i}')::uuid::text"
    typ="''"
    content="''"
    kind='ad_render'
    if mark in ['click','landing','invalid']:
        kind='content_open'
        key=f"'content_open:house_banner_{mark}:'||md5('{i}')::uuid::text"
        typ="'house_banner'"
        content=f"md5('{i}')::uuid::text"
        if mark=='click': when='2026-12-13 11:59:59-03'
    return f"INSERT INTO audience.events VALUES(md5('{i}')::uuid,'{campaign}',md5('sess{session}')::uuid,md5('page{page}')::uuid,{str(staff).lower()},'{environment}','{path}','home','{kind}',{key},{typ},{content},'{when}');"

def viewed(session,page,kind='page_view',event_id='',sec=5,staff=False):
    path='/circuito/live-run-xp/' if not event_id else f'/evento/etapa{event_id}/'
    family='circuit' if not event_id else 'event'
    key={'page_view':'page_view:page','outbound_click':f'outbound_click:live_registration:{event_id}',
         'content_open':f'content_open:live_coupon_copy_success:{event_id}'}[kind]
    return f"INSERT INTO audience.events VALUES(NULL,NULL,md5('sess{session}')::uuid,md5('page{page}')::uuid,{str(staff).lower()},'prod','{path}','{family}','{kind}','{key}','{family}','{event_id}','2026-12-13 12:00:{sec}-03');"

setup = """
CREATE SCHEMA audience;
CREATE SCHEMA ads;
CREATE TABLE ads.events(delivery_id uuid,creative_id uuid,campaign_id uuid,account_id bigint,billing_model text,
    ad_type text,event_type text,valid boolean,received_at timestamptz);
CREATE TABLE ads.creatives(creative_id uuid,title text,alt_text text);
CREATE TABLE ads.deliveries(delivery_id uuid,destination_url text);
CREATE TABLE audience.events(delivery_id uuid,campaign_id uuid,session_id uuid,page_view_id uuid,is_internal boolean,
    environment text,page_path text,page_family text,event_kind text,event_key text,content_type text,content_id text,received_at timestamptz);
CREATE TABLE public.tb_evento_corridas(id_evento int,tag text,cidade text,estado text,data_inicial date,ativo boolean);
CREATE TABLE public.tb_agregadores_eventos(id_evento int,agregador_tag text);
CREATE TABLE public.tb_agregadores(agregador_tag text,agregador_tipo text,id_agrega_evento_legado int);
CREATE TABLE public.tb_agrega_eventos(id_agrega_evento int,tag text);
INSERT INTO public.tb_agregadores VALUES ('live-run-xp','circuito',NULL);
INSERT INTO public.tb_agregadores_eventos VALUES (101,'live-run-xp'),(102,'live-run-xp');
INSERT INTO public.tb_evento_corridas VALUES(101,'etapa101','A','SP','2026-12-14',true),(102,'etapa102','B','SC','2026-12-15',true);
INSERT INTO ads.creatives SELECT md5('piece'||i)::uuid, 'fixture','Art '||i FROM generate_series(1,2) i;
INSERT INTO ads.deliveries SELECT md5(i::text)::uuid, CASE WHEN i=9 THEN 'https://example.org/circuito/live-run-xp/'
    ELSE 'https://roadrunners.run/circuito/live-run-xp/?ref=ok' END FROM generate_series(1,14) i;
"""
setup += ''.join(receipt(i) for i in range(1,10))
setup += ''.join(receipt(i,'VIEWABLE_IMPRESSION') for i in range(1,5))
setup += receipt(10,account=2)+receipt(11,model='CPC')+receipt(12,when='2026-12-13 02:59:59+00')
setup += receipt(13,creative=2,when='2026-12-14 02:59:59+00')+receipt(14,when='2026-12-14 03:00:00+00')
setup += interaction(1,1,'render')+interaction(1,1,'click')+interaction(1,1,'landing',page=1,path='/circuito/live-run-xp/')
setup += interaction(2,1,'render')+interaction(3,3,'render',staff=True)+interaction(4,4,'render',environment='dev')
setup += interaction(5,5,'invalid')+interaction(6,6,'render')+interaction(6,7,'render')
setup += interaction(7,7,'click')+interaction(8,8,'render')+interaction(9,9,'render')
setup += viewed(1,1)+viewed(1,2,event_id=101,sec='10.020')+viewed(1,2,'content_open',101,sec='10.001')
setup += viewed(1,2,'outbound_click',101,sec=11)+viewed(1,3,event_id=102)+viewed(1,3,'outbound_click',102)
setup += viewed(1,4,event_id=102)+viewed(1,4,'outbound_click',102)+viewed(7,5)
setup += viewed(8,6,event_id=101)+viewed(8,7,'content_open',101)+viewed(8,8,'outbound_click',101,staff=True)
setup += viewed(8,6,'content_open',101,sec='03.900')+viewed(8,6,'outbound_click',101,sec='02.200')
setup += viewed(9,9)+viewed(9,10,event_id=101)+viewed(9,10,'outbound_click',101)
setup += viewed(3,11,event_id=101)+viewed(3,11,'outbound_click',101)

bin_path = Path(shutil.which('pg_ctl')).parent
folder = Path(tempfile.mkdtemp(prefix='business-house-pg-'))
data = folder / 'data'
pg_ctl = [bin_path/'pg_ctl','-D',data]
try:
    execute([bin_path/'initdb','-D',data,'-U','postgres','-A','trust','--no-locale','--encoding=UTF8'])
    execute(pg_ctl+['-l',folder/'postgres.log','-o',f"-F -k {folder} -c listen_addresses=''","-w","start"])
    print('Temporary database pid / start time', (data/'postmaster.pid').read_text().splitlines()[:3])
    psql=[bin_path/'psql','-X','-qAt','-v','ON_ERROR_STOP=1','-h',folder,'-U','postgres','-d','postgres']
    execute(psql,setup)
    def query(the_day):
        text=sql.replace(':start_date',f"'{the_day}'").replace(':end_date',f"'{the_day}'").replace(':campaign_id',f"'{campaign}'").replace(':account_id','1')
        return json.loads(execute(psql, f'BEGIN READ ONLY; SELECT json_agg(q) FROM ({text}) q; COMMIT;'))
    rows=query('2026-12-13')
    total=next(r for r in rows if r['row_type']=='total')
    expected=dict(impressions=4,internal_impressions=1,linked_impressions=2,raw_clicks=10,internal_clicks=1,
                  linked_clicks=5,unmatched_clicks=4,browser_clicks=2,sessions=4,arrivals=2,explicit_arrivals=1,
                  visits=2,copies=1,exits=1,acted=1)
    assert {k:total[k] for k in expected}==expected,total
    assert sorted(r['raw_clicks'] for r in rows if r['row_type']=='creative')==[1,9]
    assert [(r['row_id'],r['raw_clicks']) for r in rows if r['row_type']=='day']==[('2026-12-13',10)]
    assert sorted((r['row_id'],r['visits'],r['copies'],r['exits']) for r in rows if r['row_type']=='stage')==[('101',2,1,1),('102',1,0,1)]
    assert [(r['row_type'],r['raw_clicks'],r['sessions']) for r in query('2026-12-01')]==[('total',0,0)]
    route='/circuito/live-run-xp/'
    execute(psql,interaction(4,4,'landing',page=40,path=route)+viewed(4,40)
                 +interaction(5,5,'landing',page=50,path=route)+viewed(5,51)
                 +interaction(7,7,'click',staff=True))
    mixed=next(r for r in query('2026-12-13') if r['row_type']=='total')
    # Only a matching page can substantiate an explicit landing. Mixed traffic stays internal.
    assert [mixed[k] for k in ['raw_clicks','linked_clicks','internal_clicks','unmatched_clicks','arrivals','explicit_arrivals']]==[10,6,2,2,2,2],mixed
    print('PASS isolation, linked / internal / unmatched, repeated clicks, late render, page ordering, filters, Brasília boundaries, stage and campaign deduplication, empty period')
finally:
    for sig in [signal.SIGHUP,signal.SIGTERM,signal.SIGINT]: signal.signal(sig, signal.SIG_IGN)
    if (data/'postmaster.pid').exists():
        execute(pg_ctl+['-m','fast','-w','stop'])
    if data.exists() and (data/'PG_VERSION').exists():
        assert subprocess.run(pg_ctl+['status'],env=environment,capture_output=True).returncode==3
    shutil.rmtree(folder)
    print('Temporary database stopped and directory removed', not folder.exists())
