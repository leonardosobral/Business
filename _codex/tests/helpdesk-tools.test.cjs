const test=require('node:test');const assert=require('node:assert/strict');const vm=require('node:vm');const fs=require('node:fs');
function setup({kind='publica',retry='0',status='aberto',postedStatus=status}={}){
 const make=(value='')=>({value,textContent:'',hidden:false,disabled:false,listeners:{},classList:{toggle(){}},addEventListener(n,fn){this.listeners[n]=fn;},dispatchEvent(event){this.listeners[event.type]?.(event);form.listeners[event.type]?.(event);},focus(){},setAttribute(){},removeAttribute(){},querySelectorAll(){return [];}});
 const form=make(),editor=make('Rascunho atual'),feedback=make(),count=make(),picker=make('custom'),mode=make('publica'),noteButton=make(),replyButton=make();picker.selectedOptions=[{dataset:{text:'Modelo editado\nLinha 2'}}];
 const title=make(),visibility=make(),publicPanel=make();publicPanel.querySelectorAll=()=>[replyButton];
 const selectors={'[name="ticket_mensagem"]':editor,'[data-hd-feedback]':feedback,'[data-hd-count]':count,'[data-hd-template]':picker,'[data-hd-insert]':make(),'[name="message_kind"]:checked':mode,'[data-hd-note-button]':noteButton,'[data-hd-editor-title]':title,'[data-hd-visibility]':visibility};
 form.querySelector=s=>selectors[s];form.querySelectorAll=s=>s==='[data-hd-public-panel]'?[publicPanel]:[];
 form.dataset={status,sector:'1',retry};
 mode.value=kind;
 const nextStatus=make(postedStatus),sector=make('1'),manage=make(),writing=make(),route=make();
 writing.querySelectorAll=()=>[editor];
 route.querySelectorAll=()=>[nextStatus,sector];
 Object.assign(selectors,{'[name="ticket_status"]':nextStatus,'[name="ticket_setor_id"]':sector,
  '[data-hd-writing]':writing,'[data-hd-route]':route,'[data-hd-manage]':manage});
 const doc={querySelector:s=>s==='[data-hd-reply]'?form:null,querySelectorAll:()=>[]};const win=make();
 win.confirm=()=>true;
 vm.runInNewContext(fs.readFileSync('helpdesk/assets/workspace.js','utf8'),{document:doc,window:win,Event:class{constructor(type){this.type=type;}}});
 const select=value=>{mode.value=value;form.listeners.change();};
 const submit=value=>{
   let sent=true;
   form.listeners.submit({submitter:{value},preventDefault(){sent=false;}});
   return sent;
 };
 return {form,editor,feedback,mode,noteButton,replyButton,publicPanel,insert:selectors['[data-hd-insert]'],
   nextStatus,sector,manage,win,select,submit};
}
test('insere modelo editável sem substituir rascunho nem enviar',()=>{const s=setup();s.insert.listeners.click();assert.equal(s.editor.value,'Rascunho atual\n\nModelo editado\nLinha 2');assert.match(s.feedback.textContent,/Revise/);});
test('modo interno oculta e desabilita envio público',()=>{const s=setup();s.mode.value='nota';s.form.listeners.change();assert.equal(s.publicPanel.hidden,true);assert.equal(s.replyButton.disabled,true);assert.equal(s.noteButton.disabled,false);});
test('modo interno bloqueia submit público mesmo por Enter',()=>{const s=setup();s.mode.value='nota';let prevented=false;s.form.listeners.submit({submitter:{value:'responder_ticket'},preventDefault(){prevented=true;}});assert.equal(prevented,true);});
test('modelo grande não destrói rascunho',()=>{const s=setup();s.editor.value='x'.repeat(12000);s.insert.listeners.click();assert.equal(s.editor.value.length,12000);assert.match(s.feedback.textContent,/12.000/);});

test('rascunhos públicos e privados ficam separados ao alternar as três ações',()=>{
 const s=setup();
 s.select('nota');
 assert.equal(s.editor.value,'');
 s.editor.value='Informação reservada';
 assert.equal(s.nextStatus.disabled,true);
 s.select('gestao');
 assert.equal(s.editor.value,'');
 assert.equal(s.editor.disabled,true);
 assert.equal(s.manage.disabled,false);
 assert.equal(s.submit('responder_ticket'),false);
 s.select('publica');
 assert.equal(s.editor.disabled,false);
 assert.equal(s.editor.value,'Rascunho atual');
 s.select('nota');
 assert.equal(s.editor.value,'Informação reservada');
 assert.equal(s.submit('responder_ticket'),false);
});

test('status sugerido da resposta não altera o status nem o setor da gestão',()=>{
 for(const status of ['aberto','cliente_respondeu','em_atendimento']){
   const s=setup({status});
   assert.equal(s.nextStatus.value,status==='em_atendimento'?status:'aguardando_cliente');
   s.nextStatus.value='resolvido';
   s.sector.value='2';
   s.select('gestao');
   assert.equal(s.nextStatus.value,status);
   assert.equal(s.sector.value,'1');
   s.select('publica');
   assert.equal(s.nextStatus.value,'resolvido');
   assert.equal(s.sector.value,'2');
 }
});

test('falha de envio preserva a ação, o status escolhido e a privacidade',()=>{
 const s=setup({retry:'1',postedStatus:'em_atendimento'});
 assert.equal(s.nextStatus.value,'em_atendimento');
 const note=setup({retry:'1',kind:'nota'});
 note.select('publica');
 assert.equal(note.editor.value,'');
 note.select('nota');
 assert.equal(note.editor.value,'Rascunho atual');
});

test('navegar ou salvar com rascunho em outra aba exige confirmação',()=>{
 const s=setup();
 s.select('gestao');
 let warned=false;
 s.win.listeners.beforeunload({preventDefault(){warned=true;}});
 assert.equal(warned,true);
 s.win.confirm=()=>false;
 assert.equal(s.submit('atualizar_ticket'),false);
 s.select('nota');
 s.editor.value='Texto interno';
 assert.equal(s.submit('nota_ticket'),false);
 s.win.confirm=()=>true;
 assert.equal(s.submit('nota_ticket'),true);
 assert.equal(s.submit('nota_ticket'),false);
});
