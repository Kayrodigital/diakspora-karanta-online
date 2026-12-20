import {useState} from "react"
import {authClient} from "./platform/client"
import type {Action} from "./platform/team"

const formats:Record<string,string>={mp3:"audio/mpeg",m4a:"audio/mp4",ogg:"audio/ogg",mp4:"video/mp4",webm:"video/webm",pdf:"application/pdf"}
export function Deposit({actor,book,index,act}:{actor:string,book:string,index:number,act:Action}){
 const [file,pick]=useState<File>(),[error,fail]=useState(""),[busy,lock]=useState(false)
 function choose(files:FileList|null){
 fail("");pick(undefined)
 if(!files?.length)return
 const f=files[0],ext=f.name.split(".").pop()?.toLowerCase()||""
 if(files.length!==1||!Object.hasOwn(formats,ext)||!f.size||f.size>524288000){fail("Choisissez un fichier compatible, non vide et de 500 Mo maximum.");return}
 pick(f)
 }
 return <details className="deposit"><summary>Ajouter un support</summary>
 <form onSubmit={async e=>{
 e.preventDefault();if(!file||busy)return
 const form=e.currentTarget,fields=Object.fromEntries(new FormData(form)),ext=file.name.split(".").pop()!.toLowerCase()
 const path=["qa23",book,actor,crypto.randomUUID()+"."+ext].join("/")
 const bucket=authClient.storage.from("course-media")
 lock(true);fail("")
 try{
 const {error}=await bucket.upload(path,file,{contentType:formats[ext],upsert:false})
 if(error)throw error
 const ok=await act("attach",{index,file:{...fields,title:file.name.slice(0,180),path}})
 if(!ok){await bucket.remove([path]);fail("Rattachement non confirmé. Actualisez le cours avant de réessayer.");return}
 pick(undefined);form.reset()
 }catch{fail("Dépôt interrompu. Vérifiez le format et la connexion, puis réessayez.")}
 finally{lock(false)}
 }}>
 <fieldset disabled={busy}>
 <label className="drop" onDragOver={e=>e.preventDefault()} onDrop={e=>{e.preventDefault();if(!busy)choose(e.dataTransfer.files)}}>
 {file?file.name:"Glissez un fichier ou touchez pour choisir"}
 <small>MP3, M4A, OGG, MP4, WebM ou PDF · 500 Mo maximum</small>
 <input type="file" accept=".mp3,.m4a,.ogg,.mp4,.webm,.pdf" onChange={e=>choose(e.target.files)}/>
 </label>
 <label>Auteur ou intervenant<input name="author" required minLength={2} maxLength={140}/></label>
 <label>Source ou référence<input name="source" required minLength={2} maxLength={180}/></label>
 <label>Langue<input name="language" required minLength={2} defaultValue="Français" maxLength={60}/></label>
 <button className="btn full" disabled={!file}>{busy?"Envoi du fichier…":"Déposer ce support"}</button>
 {error&&<p role="alert">{error}</p>}
 </fieldset></form></details>
}
