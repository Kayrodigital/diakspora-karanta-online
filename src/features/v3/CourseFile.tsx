import {useState} from "react"
import {authClient,catalogClient} from "./platform/client"
export function CourseFile({path,title,staff=false}:{path:string,title:string,staff?:boolean}){
 const [url,set]=useState(""),[busy,lock]=useState(false),[error,fail]=useState(false)
 const pdf=path.endsWith(".pdf")
 async function load(){
 lock(true);fail(false)
 try{
 const {data,error}=await (staff?authClient:catalogClient).storage.from("course-media").createSignedUrl(path,3600)
 if(error||!data)throw Error()
 set(data.signedUrl)
 }catch{fail(true)}finally{lock(false)}
 }
 return <div className="studyBox">
 <strong>{title}</strong>
 {!url?<button className="row" disabled={busy} onClick={load}>{busy?"Chargement…":pdf?"Préparer le PDF":"Charger le média"}</button>:pdf?<a className="row" href={url} target="_blank" rel="noreferrer">Ouvrir le PDF ↗</a>:/\.(mp4|webm)$/.test(path)?<video controls playsInline style={{width:"100%"}} src={url}/>:<audio controls style={{width:"100%"}} src={url}/>}
 {url&&<button className="row" onClick={()=>set("")}>Fermer le support</button>}
 {error&&<p role="alert">Support indisponible. Réessayez.</p>}
 </div>
}
