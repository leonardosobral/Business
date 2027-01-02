// Referência de servidor. Não importar no app. Nenhuma dependência de credenciais pessoais.
const crypto = require('node:crypto')
const QR = require('qrcode')
const origin = 'https://business.roadrunners.run/pass/validar#'
function action(session) {
  if (!session?.nativeVerified || !session.rrId) return null
  if (session.platform === 'android') return 'google'
  if (session.platform === 'ios') return 'apple'
  return null
}
function identity(id) {
  if (!/^[1-9][0-9]*$/.test(String(id))) throw Error('ID inválido')
  return String(id)
}
async function ensure(db, id, key, version) {
  const rr = identity(id)
  if (!Buffer.isBuffer(key) || key.length!==32 || !version) throw Error('Chave não configurada')
  const existing = await db.query('SELECT 1 FROM rr_pass_member WHERE rr_id=$1',[rr])
  if (existing.rowCount) return false // nunca reativar uma credencial revogada
  const serial = crypto.randomUUID()
  const token = crypto.randomBytes(32).toString('base64url')
  const appleAuthToken = crypto.randomBytes(32).toString('hex')
  const tokenHash = crypto.createHash('sha256').update(token).digest()
  const qr = await QR.toBuffer(origin+token,{margin:4,scale:8,errorCorrectionLevel:'M'})
  const iv = crypto.randomBytes(12)
  const cipher = crypto.createCipheriv('aes-256-gcm',key,iv)
  cipher.setAAD(Buffer.from(rr+'|'+serial+'|'+version))
  const data = cipher.update(JSON.stringify({token,appleAuthToken,qr:qr.toString('base64')}))
  const sealed = Buffer.concat([iv,data,cipher.final(),cipher.getAuthTag()])
  const saved = await db.query('INSERT INTO rr_pass_member(rr_id,serial,token_hash,key_version,sealed) VALUES($1,$2,$3,$4,$5) ON CONFLICT(rr_id) DO NOTHING',[rr,serial,tokenHash,version,sealed])
  return saved.rowCount===1
}
async function loadForIssuer(db, session, resolveKey) {
  const provider = action(session)
  if (!provider) throw Error('Sessão nativa obrigatória')
  const rr = identity(session.rrId)
  const {rows:[row]} = await db.query('SELECT serial,key_version,sealed FROM rr_pass_member WHERE rr_id=$1 AND revoked_at IS NULL',[rr])
  if (!row) throw Error('Indisponível')
  const s=row.sealed
  const cipher=crypto.createDecipheriv('aes-256-gcm',await resolveKey(row.key_version),s.subarray(0,12))
  cipher.setAAD(Buffer.from(rr+'|'+row.serial+'|'+row.key_version))
  cipher.setAuthTag(s.subarray(-16))
  const value=JSON.parse(Buffer.concat([cipher.update(s.subarray(12,-16)),cipher.final()]).toString())
  // Resultado exclusivo para a camada de emissão no servidor. Nunca repassar o objeto inteiro ao app.
  return {provider,rrId:rr,serial:row.serial,...value}
}
async function backfill(db,key,version,checkpoint=0,onBatch=async()=>{}) {
  // Leo deve mapear rr_pass_eligible(rr_id) para a fonte de contas elegíveis, com um ID único e positivo.
  let cursor=String(checkpoint), created=0, total=0
  for (;;) {
    const {rows}=await db.query('SELECT rr_id FROM rr_pass_eligible WHERE rr_id>$1 ORDER BY rr_id LIMIT 250',[cursor])
    if (!rows.length) return {created,total,cursor}
    for (const {rr_id} of rows) {
      if(await ensure(db,rr_id,key,version)) created++
      total++
      cursor=String(rr_id)
    }
    await onBatch({created,total,cursor})
  }
}
module.exports={ensure,action,loadForIssuer,backfill}
