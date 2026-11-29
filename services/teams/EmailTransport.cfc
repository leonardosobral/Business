component output=false {
    public boolean function configured() {
        return new services.TransactionalMail().configured();
    }

    public string function enviarEmail(required string assunto,required string conteudo,required string emailDestinatario,required string nomeDestinatario) {
        var address=trim(emailDestinatario);
        if(!isValid('email',address)||reFind('[,;<>\r\n]',address))return 'ERRO';
        var safeSubject=left(reReplace(assunto,'[\r\n]',' ','all'),200);
        try {
            var receipt=new services.TransactionalMail().send({to=address,subject=safeSubject,body=conteudo});
            return receipt.accepted?'OK':'ERRO';
        }catch(any failed){writeLog(file='teams-mail',type='error',text='delivery_failed type=' & failed.type);return 'ERRO';}
    }
}
