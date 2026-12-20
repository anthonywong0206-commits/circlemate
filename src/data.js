import { createClient } from '@supabase/supabase-js'
const url=import.meta.env.VITE_SUPABASE_URL
const key=import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY || import.meta.env.VITE_SUPABASE_ANON_KEY
export const demo = !(url && key && !url.includes('YOUR-PROJECT'))
export const supabase=demo?null:createClient(url,key)
// Select the isolated shared-project namespace only when explicitly configured.
const prefix=import.meta.env.VITE_SUPABASE_NAMESPACE==='circlemate'?'circlemate_':''
const dbTable=name=>supabase.from(prefix+name)
const dbRpc=(name,args)=>supabase.rpc(prefix+name,args)
const roomsRelation=prefix?'rooms:circlemate_rooms(id,name,description)':'rooms(id,name,description)'
export const zodiac=['白羊座','金牛座','雙子座','巨蟹座','獅子座','處女座','天秤座','天蠍座','人馬座','山羊座','水瓶座','雙魚座']
export const mbti=['INTJ','INTP','ENTJ','ENTP','INFJ','INFP','ENFJ','ENFP','ISTJ','ISFJ','ESTJ','ESFJ','ISTP','ISFP','ESTP','ESFP']
export const districts=['中西區','灣仔區','東區','南區','油尖旺區','深水埗區','九龍城區','黃大仙區','觀塘區','荃灣區','葵青區','沙田區','大埔區','北區','元朗區','屯門區','西貢區','離島區']
export const interestPresets=['行山','旅行','咖啡','美食','烹飪','閱讀','攝影','音樂','電影','追劇','唱歌','桌遊','打機','健身','跑步','瑜伽','籃球','足球','羽毛球','游泳','藝術','手作','設計','科技','寵物','義工服務','社區服務','心理健康','青少年服務','社會政策']
export function normalizeInstagram(raw){
 const input=String(raw||'').trim();if(!input)return ''
 let handle=input.replace(/^@/,'')
 if(/^(https?:\/\/)?(?:www\.)?instagram\.com\//i.test(input)){
  try{const u=new URL(/^https?:\/\//i.test(input)?input:'https://'+input);if(!['instagram.com','www.instagram.com'].includes(u.hostname.toLowerCase())||u.username||u.password||u.port)return null;handle=u.pathname.replace(/^\//,'').replace(/\/$/,'')}catch{return null}
 }
 if(!/^[A-Za-z0-9._]{1,30}$/.test(handle)||['p','reel','reels','stories','explore','accounts','direct'].includes(handle.toLowerCase()))return null
 return 'https://www.instagram.com/'+handle+'/'
}
export const adminId='demo-admin'
export const memberId='demo-member'
export const initialRoomId='demo-room'
export const initialInvite='CIRCLEMATE'
const demoRoom={id:'demo-room',name:'社工同學會',description:'認識同學、交流經驗，一起成長。',role:'admin',code:'CIRCLEMATE'}
const members=[
 {id:'demo-1',district:'九龍城區',instagram_url:'',name:'陳芷晴',age:24,zodiac:'天秤座',mbti:'ENFP',experience:'社區服務及長者服務實習',bio:'喜歡接觸不同社群，關心社區議題，最近對長者服務與社區營造特別感興趣！期待認識不同路向的人，一齊交流學習～',interests:['社區服務','行山','咖啡','攝影','閱讀'],avatar_url:'/avatars/1.jpg',values:{'field-1':'社會工作（榮譽）學士','field-2':'第一組'}},
 {id:'demo-2',district:'觀塘區',instagram_url:'',name:'梁家樂',age:25,zodiac:'獅子座',mbti:'INTP',experience:'青年發展及活動策劃',bio:'喜歡用新方法解決問題。平時會打羽毛球，亦鍾意發掘好食嘅小店。',interests:['心理健康','籃球','科技'],avatar_url:'/avatars/2.jpg',values:{'field-1':'社會工作（榮譽）學士','field-2':'第二組'}},
 {id:'demo-3',district:'沙田區',instagram_url:'',name:'黃詠琳',age:23,zodiac:'雙魚座',mbti:'ESFJ',experience:'青少年服務及義工活動',bio:'最開心係同大家合作完成一件有意義嘅事。希望透過交流學習不同服務經驗。',interests:['青少年服務','藝術','音樂'],avatar_url:'/avatars/3.jpg',values:{'field-1':'心理學','field-2':'第一組'}},
 {id:'demo-4',district:'油尖旺區',instagram_url:'',name:'鄭浩賢',age:24,zodiac:'巨蟹座',mbti:'INFJ',experience:'社區工作及研究',bio:'對社區發展與社會政策有興趣。喜歡閱讀、紀錄生活同探索香港不同角落。',interests:['社區服務','閱讀','攝影'],avatar_url:'/avatars/4.jpg',values:{'field-1':'社會工作（榮譽）學士','field-2':'第二組'}},
 {id:'demo-5',district:'東區',instagram_url:'',name:'何嘉敏',age:29,zodiac:'水瓶座',mbti:'ENFJ',experience:'精神健康推廣、團體工作',bio:'正在探索藝術與精神健康服務的可能性，歡迎分享創意和生活小事。',interests:['心理健康','咖啡','藝術'],avatar_url:'/avatars/5.jpg',values:{'field-1':'心理學','field-2':'第三組'}},
 {id:'demo-6',district:'荃灣區',instagram_url:'',name:'林俊傑',age:28,zodiac:'山羊座',mbti:'ISTJ',experience:'非牟利機構行政及社會服務',bio:'工作以外會行山同煮飯。希望同唔同背景嘅同學互相學習。',interests:['行山','社會政策','咖啡'],avatar_url:'/avatars/6.jpg',values:{'field-1':'社會工作（榮譽）學士','field-2':'第三組'}},
]
const seed={rooms:[demoRoom],fields:{'demo-room':[{id:'field-1',label:'修讀領域',options:['社會工作（榮譽）學士','心理學','其他'],position:0},{id:'field-2',label:'組別',options:['第一組','第二組','第三組'],position:1}]},profiles:{'demo-room':members},favorites:{},submissions:{'demo-room':[]},members:{'demo-room':[{user_id:adminId,role:'admin'},{user_id:memberId,role:'member'}]}}
const read=()=>{try{return JSON.parse(localStorage.getItem('circlemate-demo-v4'))||structuredClone(seed)}catch{return structuredClone(seed)}}
const write=s=>{localStorage.setItem('circlemate-demo-v4',JSON.stringify(s))}
const check=({data,error})=>{if(error)throw Error(error.message);return data}
function demoRole(s,r,u){return s.members[r]?.find(m=>m.user_id===u)?.role}
function requireAdmin(s,r,u){if(demoRole(s,r,u)!=='admin')throw Error('只有管理員可以管理公開檔案。')}
function requireMember(s,r,u){if(!demoRole(s,r,u))throw Error('你尚未加入此房間。')}
const favKey=(r,u)=>r+':'+u
function cleanPayload(p){return {name:p.name.trim(),age:p.age||null,district:(p.district||'').trim(),instagram_url:normalizeInstagram(p.instagram_url)||'',zodiac:p.zodiac||'',mbti:p.mbti||'',experience:p.experience||'',bio:p.bio||'',interests:p.interests||[],values:p.values||{},avatar_path:p.avatar_path||null}}
export async function isPlatformAdmin(uid){
 if(demo)return uid===adminId
 return check(await dbRpc('is_platform_admin'))
}
export async function getManagedRooms(uid){
 if(demo){if(uid!==adminId)throw Error('只有平台管理員可管理房間。');const s=read();return s.rooms.filter(r=>demoRole(s,r.id,uid)==='admin').map(r=>({id:r.id,name:r.name,description:r.description}))}
 return check(await dbRpc('managed_rooms'))
}
export async function getRoom(roomId,uid){
 if(demo){const s=read(),role=demoRole(s,roomId,uid),r=s.rooms.find(x=>x.id===roomId);return role&&r?{id:r.id,name:r.name,description:r.description,role}:null}
 if(!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(roomId))return null
 const row=check(await dbTable('room_members').select('role,'+roomsRelation).eq('user_id',uid).eq('room_id',roomId).maybeSingle())
 return row?.rooms?{...row.rooms,role:row.role}:null
}
export async function loadRoom(roomId,uid){
 if(demo){const s=read();requireMember(s,roomId,uid);const role=demoRole(s,roomId,uid);return {profiles:s.profiles[roomId]||[],fields:s.fields[roomId]||[],favorites:s.favorites[favKey(roomId,uid)]||[],members:role==='admin'?s.members[roomId]:s.members[roomId].filter(m=>m.user_id===uid),submissions:(s.submissions[roomId]||[]).filter(x=>role==='admin'||x.submitted_by===uid)}}
 const [p,f,v,fa,m,ss]=await Promise.all([
 dbTable('profiles').select('*').eq('room_id',roomId).order('updated_at',{ascending:false}),
 dbTable('room_fields').select('*').eq('room_id',roomId).order('position'),
 dbTable('profile_values').select('*').eq('room_id',roomId),
 dbTable('favorites').select('target_profile_id').eq('room_id',roomId).eq('user_id',uid),
 dbTable('room_members').select('user_id,role,joined_at').eq('room_id',roomId),
 dbTable('profile_submissions').select('*').eq('room_id',roomId).order('created_at',{ascending:false})
 ])
 const profiles=check(p),fields=check(f),values=check(v),favorites=check(fa).map(x=>x.target_profile_id),roomMembers=check(m),submissions=check(ss)
 const paths=[...new Set([...profiles.map(p=>p.avatar_path),...submissions.map(s=>s.payload?.avatar_path)].filter(Boolean))]
 const signed=paths.length?await supabase.storage.from('circlemate-avatars').createSignedUrls(paths,3600):{data:[]}
 const urls=Object.fromEntries((signed.data||[]).filter(x=>x.signedUrl).map(x=>[x.path,x.signedUrl]))
 return {profiles:profiles.map(p=>({...p,avatar_url:urls[p.avatar_path],values:Object.fromEntries(values.filter(v=>v.profile_id===p.id).map(v=>[v.field_id,v.value]))})),fields,favorites,members:roomMembers,submissions:submissions.map(s=>({...s,payload:{...s.payload,avatar_url:urls[s.payload?.avatar_path]}}))}
}
export async function createRoom(name,description,uid){
 if(demo){if(uid!==adminId)throw Error('只有平台管理員可以建立房間。');const s=read(),id=crypto.randomUUID(),code=crypto.randomUUID().replaceAll('-','').toUpperCase();s.rooms.push({id,name,description,code});s.members[id]=[{user_id:uid,role:'admin'}];s.profiles[id]=[];s.fields[id]=[];s.submissions[id]=[];write(s);return {room_id:id,code}}
 return check(await dbRpc('create_room',{n:name,d:description}))
}
export async function joinRoomLink(roomId,code,uid){
 if(demo){const s=read(),room=s.rooms.find(r=>(!roomId||r.id===roomId)&&r.code===code.trim().toUpperCase());if(!room)throw Error('房間邀請連結無效或已失效。');if(!demoRole(s,room.id,uid))s.members[room.id].push({user_id:uid,role:'member'});write(s);return room.id}
 return check(await dbRpc('join_room_link',{r:roomId||null,c:code.trim()}))
}
export async function getInvite(roomId,rotate=false,uid){
 if(demo){const s=read();requireAdmin(s,roomId,uid);const r=s.rooms.find(r=>r.id===roomId);if(rotate){r.code=crypto.randomUUID().replaceAll('-','').toUpperCase();write(s)}return r.code}
 return check(await dbRpc('invite_code',{r:roomId,rotate}))
}
export async function updateRoom(roomId,name,description,uid){
 if(demo){const s=read();requireAdmin(s,roomId,uid);Object.assign(s.rooms.find(r=>r.id===roomId),{name,description});write(s);return}
 check(await dbTable('rooms').update({name,description}).eq('id',roomId))
}
async function picture(roomId,uid,p,file){
 if(!file)return {path:p.avatar_path||null,url:p.avatar_url,uploaded:false}
 const ext=({'image/jpeg':'jpg','image/png':'png','image/webp':'webp'})[file.type]
 if(!ext||file.size>5242880)throw Error('只接受 5 MB 以內的 JPG、PNG 或 WebP 圖片。')
 if(demo){if(file.size>2000000)throw Error('示範模式請選擇 2 MB 以下圖片。');return {path:null,url:await new Promise((resolve,reject)=>{const r=new FileReader();r.onload=()=>resolve(r.result);r.onerror=reject;r.readAsDataURL(file)}),uploaded:false}}
 const path=roomId+'/'+uid+'/'+crypto.randomUUID()+'.'+ext
 check(await supabase.storage.from('circlemate-avatars').upload(path,file,{contentType:file.type}))
 return {path,uploaded:true}
}
async function uploadAndCall(roomId,uid,p,file,callback){
 const pic=await picture(roomId,uid,p,file),payload={...cleanPayload(p),avatar_path:pic.path}
 try{return await callback(payload,pic)}catch(e){if(pic.uploaded)await supabase.storage.from('circlemate-avatars').remove([pic.path]);throw e}
}
export async function submitProfile(roomId,uid,p,file,consent){
 if(!consent)throw Error('請先確認已取得本人同意。')
 return uploadAndCall(roomId,uid,p,file,async(payload,pic)=>{
  if(demo){const s=read();requireMember(s,roomId,uid);const id=crypto.randomUUID();s.submissions[roomId].unshift({id,submitted_by:uid,payload:{...payload,avatar_url:pic.url},consent_confirmed:true,status:'pending',created_at:new Date().toISOString(),review_message:''});write(s);return id}
  return check(await dbRpc('submit_person',{r:roomId,p:payload,consent:true}))
 })
}
export async function savePerson(roomId,uid,p,file,profileId=null){
 return uploadAndCall(roomId,uid,p,file,async(payload,pic)=>{
  if(demo){const s=read();requireAdmin(s,roomId,uid);const arr=s.profiles[roomId]||[],id=profileId||crypto.randomUUID();if(profileId&&!arr.some(x=>x.id===id))throw Error('找不到檔案。');const profile={...payload,id,avatar_url:pic.url};s.profiles[roomId]=profileId?arr.map(x=>x.id===id?profile:x):[...arr,profile];write(s);return id}
  return check(await dbRpc('save_person',{r:roomId,pid:profileId,p:payload}))
 })
}
export async function approveSubmission(roomId,uid,sid,p,file){
 return uploadAndCall(roomId,uid,p,file,async(payload,pic)=>{
  if(demo){const s=read();requireAdmin(s,roomId,uid);const sub=s.submissions[roomId].find(x=>x.id===sid);if(!sub||sub.status!=='pending')throw Error('此提交已處理。');const id=crypto.randomUUID();s.profiles[roomId].push({...payload,id,avatar_url:pic.url});Object.assign(sub,{status:'approved',published_profile_id:id,reviewed_at:new Date().toISOString(),reviewed_by:uid});write(s);return id}
  return check(await dbRpc('approve_person',{sid,p:payload}))
 })
}
export async function rejectSubmission(roomId,uid,sid,message=''){
 if(demo){const s=read();requireAdmin(s,roomId,uid);const sub=s.submissions[roomId].find(x=>x.id===sid);if(!sub||sub.status!=='pending')throw Error('此提交已處理。');Object.assign(sub,{status:'rejected',review_message:message,reviewed_at:new Date().toISOString(),reviewed_by:uid});write(s);return}
 check(await dbRpc('reject_person',{sid,message}))
}
export async function deletePerson(roomId,uid,pid){
 if(demo){const s=read();requireAdmin(s,roomId,uid);s.profiles[roomId]=s.profiles[roomId].filter(p=>p.id!==pid);for(const k of Object.keys(s.favorites))if(k.startsWith(roomId+':'))s.favorites[k]=s.favorites[k].filter(x=>x!==pid);write(s);return}
 check(await dbTable('profiles').delete().eq('id',pid).eq('room_id',roomId))
}
export async function toggleFavorite(roomId,uid,target,active){
 if(demo){const s=read();requireMember(s,roomId,uid);const k=favKey(roomId,uid),favorites=s.favorites[k]||[];s.favorites[k]=active?favorites.filter(x=>x!==target):[...new Set([...favorites,target])];write(s);return}
 if(active)check(await dbTable('favorites').delete().eq('room_id',roomId).eq('user_id',uid).eq('target_profile_id',target))
 else check(await dbTable('favorites').insert({room_id:roomId,user_id:uid,target_profile_id:target}))
}
export async function saveField(roomId,field,uid){
 if(demo){const s=read();requireAdmin(s,roomId,uid);const fields=s.fields[roomId]||[],id=field.id||crypto.randomUUID(),previous=fields.find(f=>f.id===id);const updated={...field,id,position:field.position??fields.length};s.fields[roomId]=previous?fields.map(f=>f.id===id?updated:f):[...fields,updated];for(const p of s.profiles[roomId]||[]){if(p.values?.[id]&&!updated.options.includes(p.values[id]))delete p.values[id]}write(s);return}
 const {id,label,options,position}=field
 if(id)check(await dbTable('room_fields').update({label,options,position}).eq('id',id).eq('room_id',roomId))
 else check(await dbTable('room_fields').insert({room_id:roomId,label,options,position}))
}
export async function deleteField(roomId,id,uid){
 if(demo){const s=read();requireAdmin(s,roomId,uid);s.fields[roomId]=(s.fields[roomId]||[]).filter(f=>f.id!==id);for(const p of s.profiles[roomId]||[])delete p.values?.[id];write(s);return}
 check(await dbTable('room_fields').delete().eq('room_id',roomId).eq('id',id))
}
export async function removeMember(roomId,uid,admin){
 if(demo){const s=read();requireAdmin(s,roomId,admin);s.members[roomId]=s.members[roomId].filter(p=>p.user_id!==uid);write(s);return}
 check(await dbTable('room_members').delete().eq('room_id',roomId).eq('user_id',uid))
}
export function readDemoUser(role='admin'){return role==='admin'?{id:adminId,email:'demo-admin@circlemate.local'}:{id:memberId,email:'demo-member@circlemate.local'}}
