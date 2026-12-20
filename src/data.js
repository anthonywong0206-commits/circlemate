import { createClient } from '@supabase/supabase-js'
const url=import.meta.env.VITE_SUPABASE_URL
const key=import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY || import.meta.env.VITE_SUPABASE_ANON_KEY
export const demo = !(url && key && !url.includes('YOUR-PROJECT'))
export const supabase=demo?null:createClient(url,key)
export const zodiac=['白羊座','金牛座','雙子座','巨蟹座','獅子座','處女座','天秤座','天蠍座','人馬座','山羊座','水瓶座','雙魚座']
export const mbti=['INTJ','INTP','ENTJ','ENTP','INFJ','INFP','ENFJ','ENFP','ISTJ','ISFJ','ESTJ','ESFJ','ISTP','ISFP','ESTP','ESFP']
export const meId='demo-me'
const demoRoom={id:'demo-room',name:'社工同學會',description:'認識同學、交流經驗，一起成長。',role:'admin',code:'CIRCLEMATE'}
const members=[
 {user_id:'demo-1',name:'陳芷晴',age:24,zodiac:'天秤座',mbti:'ENFP',experience:'社區服務及長者服務實習',bio:'喜歡接觸不同社群，關心社區議題，最近對長者服務與社區營造特別感興趣！期待認識不同路向的人，一齊交流學習～',interests:['社區服務','行山','咖啡','攝影','閱讀'],avatar_url:'/avatars/1.jpg',values:{'field-1':'社會工作（榮譽）學士','field-2':'第一組'}},
 {user_id:'demo-2',name:'梁家樂',age:25,zodiac:'獅子座',mbti:'INTP',experience:'青年發展及活動策劃',bio:'喜歡用新方法解決問題。平時會打羽毛球，亦鍾意發掘好食嘅小店。',interests:['心理健康','籃球','科技'],avatar_url:'/avatars/2.jpg',values:{'field-1':'社會工作（榮譽）學士','field-2':'第二組'}},
 {user_id:'demo-3',name:'黃詠琳',age:23,zodiac:'雙魚座',mbti:'ESFJ',experience:'青少年服務及義工活動',bio:'最開心係同大家合作完成一件有意義嘅事。希望透過交流學習不同服務經驗。',interests:['青少年服務','藝術','音樂'],avatar_url:'/avatars/3.jpg',values:{'field-1':'心理學','field-2':'第一組'}},
 {user_id:'demo-4',name:'鄭浩賢',age:24,zodiac:'巨蟹座',mbti:'INFJ',experience:'社區工作及研究',bio:'對社區發展與社會政策有興趣。喜歡閱讀、紀錄生活同探索香港不同角落。',interests:['社區服務','閱讀','攝影'],avatar_url:'/avatars/4.jpg',values:{'field-1':'社會工作（榮譽）學士','field-2':'第二組'}},
 {user_id:'demo-5',name:'何嘉敏',age:29,zodiac:'水瓶座',mbti:'ENFJ',experience:'精神健康推廣、團體工作',bio:'正在探索藝術與精神健康服務的可能性，歡迎分享創意和生活小事。',interests:['心理健康','咖啡','藝術'],avatar_url:'/avatars/5.jpg',values:{'field-1':'心理學','field-2':'第三組'}},
 {user_id:'demo-6',name:'林俊傑',age:28,zodiac:'山羊座',mbti:'ISTJ',experience:'非牟利機構行政及社會服務',bio:'工作以外會行山同煮飯。希望同唔同背景嘅同學互相學習。',interests:['行山','社會政策','咖啡'],avatar_url:'/avatars/6.jpg',values:{'field-1':'社會工作（榮譽）學士','field-2':'第三組'}},
 {user_id:meId,name:'我的檔案',age:null,zodiac:'',mbti:'',experience:'',bio:'',interests:[],values:{}},
]
const seed={rooms:[demoRoom],fields:{'demo-room':[{id:'field-1',label:'修讀領域',options:['社會工作（榮譽）學士','心理學','其他'],position:0},{id:'field-2',label:'組別',options:['第一組','第二組','第三組'],position:1}]},profiles:{'demo-room':members},favorites:{'demo-room':[]}}
const read=()=>{try{return JSON.parse(localStorage.getItem('circlemate-demo-v2'))||structuredClone(seed)}catch{return structuredClone(seed)}}
const write=s=>{localStorage.setItem('circlemate-demo-v2',JSON.stringify(s))}
const check=({data,error})=>{if(error)throw Error(error.message);return data}
export async function getRooms(uid){
 if(demo)return read().rooms
 const rows=check(await supabase.from('room_members').select('role,rooms(id,name,description)').eq('user_id',uid))
 return rows.map(x=>({...x.rooms,role:x.role}))
}
export async function loadRoom(roomId,uid){
 if(demo){const s=read();return {profiles:s.profiles[roomId]||[],fields:s.fields[roomId]||[],favorites:s.favorites[roomId]||[],members:(s.profiles[roomId]||[]).map(p=>({user_id:p.user_id,role:p.user_id===meId?'admin':'member'}))}}
 const [p,f,v,fa,m]=await Promise.all([
 supabase.from('profiles').select('*').eq('room_id',roomId).order('updated_at',{ascending:false}),
 supabase.from('room_fields').select('*').eq('room_id',roomId).order('position'),
 supabase.from('profile_values').select('*').eq('room_id',roomId),
 supabase.from('favorites').select('target_user_id').eq('room_id',roomId).eq('user_id',uid),
 supabase.from('room_members').select('user_id,role,joined_at').eq('room_id',roomId)
 ])
 const profiles=check(p),fields=check(f),values=check(v),favorites=check(fa).map(x=>x.target_user_id),roomMembers=check(m)
 const paths=profiles.filter(p=>p.avatar_path).map(p=>p.avatar_path)
 const signed=paths.length?await supabase.storage.from('circlemate-avatars').createSignedUrls(paths,3600):{data:[]}
 const urls=Object.fromEntries((signed.data||[]).filter(x=>x.signedUrl).map(x=>[x.path,x.signedUrl]))
 return {profiles:profiles.map(p=>({...p,avatar_url:urls[p.avatar_path],values:Object.fromEntries(values.filter(v=>v.user_id===p.user_id).map(v=>[v.field_id,v.value]))})),fields,favorites,members:roomMembers}
}
export async function createRoom(name,description){
 if(demo){const s=read(),id=crypto.randomUUID(),code=crypto.randomUUID().replaceAll('-','').slice(0,12).toUpperCase();s.rooms.push({id,name,description,code,role:'admin'});s.profiles[id]=[{user_id:meId,name:'我的檔案',interests:[],values:{}}];s.fields[id]=[];s.favorites[id]=[];write(s);return {room_id:id,code}}
 return check(await supabase.rpc('create_room',{n:name,d:description}))
}
export async function joinRoom(code){
 if(demo){const room=read().rooms.find(r=>r.code===code.trim().toUpperCase());if(!room)throw Error('邀請碼無效。示範房間邀請碼為 CIRCLEMATE。');return room.id}
 return check(await supabase.rpc('join_room',{c:code}))
}
export async function getInvite(roomId,rotate=false){
 if(demo){const s=read(),r=s.rooms.find(r=>r.id===roomId);if(rotate){r.code=crypto.randomUUID().replaceAll('-','').slice(0,12).toUpperCase();write(s)}return r.code}
 return check(await supabase.rpc('invite_code',{r:roomId,rotate}))
}
export async function updateRoom(roomId,name,description){
 if(demo){const s=read(),r=s.rooms.find(r=>r.id===roomId);Object.assign(r,{name,description});write(s);return}
 check(await supabase.from('rooms').update({name,description}).eq('id',roomId))
}
export async function saveProfile(roomId,uid,p,file){
 const values=p.values||{}
 if(demo){
  const s=read(),arr=s.profiles[roomId]||[],old=arr.find(x=>x.user_id===uid)
  let avatar_url=p.avatar_url
  if(file)avatar_url=await new Promise((resolve,reject)=>{const r=new FileReader();r.onload=()=>resolve(r.result);r.onerror=reject;r.readAsDataURL(file)})
  const profile={...p,user_id:uid,avatar_url,values};s.profiles[roomId]=old?arr.map(x=>x.user_id===uid?profile:x):[...arr,profile];write(s);return
 }
 let path=p.avatar_path||null
 if(file){
  const ext=({ 'image/jpeg':'jpg','image/png':'png','image/webp':'webp' })[file.type]
  if(!ext || file.size>5242880)throw Error('只接受 5 MB 以內的 JPG、PNG 或 WebP 圖片。')
  const newPath=roomId+'/'+uid+'/'+crypto.randomUUID()+'.'+ext
  check(await supabase.storage.from('circlemate-avatars').upload(newPath,file,{contentType:file.type}))
  path=newPath
 }
 const {name,age,zodiac,mbti,experience,bio,interests}=p
 try {check(await supabase.from('profiles').upsert({room_id:roomId,user_id:uid,name,age:age||null,zodiac:zodiac||'',mbti:mbti||'',experience:experience||'',bio:bio||'',interests:interests||[],avatar_path:path,updated_at:new Date().toISOString()}))}
 catch(error){if(file&&path)await supabase.storage.from('circlemate-avatars').remove([path]);throw error}
 if(file&&p.avatar_path&&p.avatar_path!==path)await supabase.storage.from('circlemate-avatars').remove([p.avatar_path])
 for(const [field_id,value] of Object.entries(values)){
  if(value)check(await supabase.from('profile_values').upsert({room_id:roomId,user_id:uid,field_id,value}))
  else check(await supabase.from('profile_values').delete().eq('room_id',roomId).eq('user_id',uid).eq('field_id',field_id))
 }
}
export async function toggleFavorite(roomId,uid,target,active){
 if(demo){const s=read(),favorites=s.favorites[roomId]||[];s.favorites[roomId]=active?favorites.filter(x=>x!==target):[...new Set([...favorites,target])];write(s);return}
 if(active)check(await supabase.from('favorites').delete().eq('room_id',roomId).eq('user_id',uid).eq('target_user_id',target))
 else check(await supabase.from('favorites').insert({room_id:roomId,user_id:uid,target_user_id:target}))
}
export async function saveField(roomId,field){
 if(demo){const s=read(),fields=s.fields[roomId]||[],id=field.id||crypto.randomUUID(),previous=fields.find(f=>f.id===id);const updated={...field,id,position:field.position??fields.length};s.fields[roomId]=previous?fields.map(f=>f.id===id?updated:f):[...fields,updated];for(const p of s.profiles[roomId]||[]){if(p.values?.[id]&&!updated.options.includes(p.values[id]))delete p.values[id]}write(s);return}
 const {id,label,options,position}=field
 if(id)check(await supabase.from('room_fields').update({label,options,position}).eq('id',id).eq('room_id',roomId))
 else check(await supabase.from('room_fields').insert({room_id:roomId,label,options,position}))
}
export async function deleteField(roomId,id){
 if(demo){const s=read();s.fields[roomId]=(s.fields[roomId]||[]).filter(f=>f.id!==id);for(const p of s.profiles[roomId]||[])delete p.values?.[id];write(s);return}
 check(await supabase.from('room_fields').delete().eq('id',id).eq('room_id',roomId))
}
export async function removeMember(roomId,uid){
 if(demo){const s=read();s.profiles[roomId]=s.profiles[roomId].filter(p=>p.user_id!==uid);s.favorites[roomId]=(s.favorites[roomId]||[]).filter(x=>x!==uid);write(s);return}
 check(await supabase.from('room_members').delete().eq('room_id',roomId).eq('user_id',uid))
}
export function readDemoUser(){return {id:meId,email:'demo@circlemate.local'}}
