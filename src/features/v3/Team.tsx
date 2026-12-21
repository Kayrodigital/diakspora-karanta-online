import {CourseChoice} from "./CourseChoice"
import {Overview} from "./Beta"
import {adminCall} from "./platform/admin"
import {Admin,TeacherQueue} from "./Admin"
import {useEffect,useState} from "react"
import {Link,useNavigate} from "@tanstack/react-router"
import {useQueryClient} from "@tanstack/react-query"
import {ArrowUp,ArrowDown,BookOpen,MessagesSquare,ClipboardCheck,ArrowLeft,RefreshCw} from "lucide-react"
import {teamCall,stages,type Action,type Workspace,type BookDraft,type Params,type Unit} from "./platform/team"
import {authClient} from "./platform/client"
import {CourseFile} from "./CourseFile"
import {Deposit} from "./Deposit"
import {useQA} from "./platform/catalogue"
import "./team.css"

function LessonForm({unit,index,act,chapters}:{unit?:Unit,index?:number,act:Action,chapters:string[]}){
 return <details className="workForm"><summary>{unit?"Modifier la séance":"+ Ajouter une séance"}</summary>
 <form onSubmit={async e=>{
 e.preventDefault();const form=e.currentTarget
 if(await act(unit?"edit":"add",{index,...Object.fromEntries(new FormData(form))})){
 form.reset();form.closest("details")?.removeAttribute("open")
 }
 }}>
 <label>Chapitre<input name="chapter" list="chapters23" readOnly={!!unit} defaultValue={unit?.chapter??chapters.at(-1)??"Chapitre 1"} minLength={2} maxLength={150} required/></label>
 {!unit&&<datalist id="chapters23">{chapters.map(c=><option key={c} value={c}/>)}</datalist>}
 <label>Titre de la séance<input required name="title" defaultValue={unit?.title} minLength={2} maxLength={180}/></label>
 <label>Texte de la leçon<textarea name="summary" dir="auto" defaultValue={unit?.summary} maxLength={10000}/></label>
 <small>La leçon et sa première séance portent le même titre. Vous pourrez ensuite ajouter un fichier.</small>
 <button className="btn full">Enregistrer le brouillon</button>
 </form></details>
}

function Editor({work,b,act}:{work:Workspace,b:BookDraft,act:Action}){
 const teacher=work.role==="teacher",editable=b.stage!=="review",chapters=[...new Set(b.items.map(u=>u.chapter))]
 const {rows}=useQA(true)
 const live=rows?.flatMap(d=>d.books).find(x=>x.id===b.id)?.chapters.flatMap(c=>c.lessons.flatMap(l=>l.sessions.map(s=>s.id)))??(rows?[]:undefined)
 const [confirmed,set]=useState<number>()
 const confirm=confirmed===b.rev
 const discipline=work.subjects.find(x=>x.id===b.subject)?.name
 return <>
 <section className="desk">
 <small className="label">{discipline} · V{b.rev} · {stages[b.stage]}</small>
 <h2>{b.title}</h2>
 <p>{b.items.length} séance{b.items.length!==1?"s":""} · {b.live?"Version "+b.live+" en ligne":"Cours non publié"}</p>
 {b.reason&&<p className="notice">Correction demandée · {b.reason}</p>}
 {b.stage==="draft"&&b.items.length>0&&<button className="btn full" onClick={()=>act("submit")}>Soumettre à la relecture</button>}
 {b.stage==="review"&&(teacher?<><p>Vérifiez les séances et leurs supports avant de donner votre accord pédagogique.</p>
 <button className="btn full" onClick={()=>act("approve")}>Approuver la version {b.rev}</button>
 <details><summary>Demander une correction</summary><form onSubmit={e=>{e.preventDefault();void act("return",{body:new FormData(e.currentTarget).get("body")})}}><label>Que faut-il corriger ?<textarea name="body" minLength={2} maxLength={1000} required/></label><button className="btn soft">Renvoyer à la préparation</button></form></details></>:<p>Le professeur doit maintenant relire cette version.</p>)}
 {b.stage==="approved"&&(work.publisher?<><label className="check"><input type="checkbox" checked={confirm} onChange={e=>set(e.target.checked?b.rev:undefined)}/>J’ai vérifié les droits de diffusion gratuite en QA pour cette version et tous ses supports.</label>
 {confirm&&<button className="btn gold full" onClick={()=>act("publish",{rights:true,confirm:true})}>Publier la version {b.rev} en QA</button>}</>:<p>Accord pédagogique reçu. Publication réservée au responsable habilité.</p>)}
 {editable&&<LessonForm act={act} chapters={chapters}/>}
 </section>
 {chapters.map(ch=><section key={ch} className="desk">
 <h3>{ch}</h3>
 {b.items.map((u,i)=>u.chapter!==ch?null:<details key={u.id} className="unit">
 <summary>{i+1}. {u.title}</summary>
 <small>{discipline} › {b.title} › {ch} › {u.title}</small>
 {u.summary&&<p dir="auto" style={{whiteSpace:"pre-wrap"}}>{u.summary}</p>}
 {live?.includes(u.id)&&<Link className="row" to="/v3/lecture/$sessionId" params={{sessionId:u.id}} target="_blank" rel="noopener">Voir la séance en ligne ↗</Link>}
 {editable&&<div className="moves">{[-1,1].map(d=>b.items[i+d]?.chapter===ch&&<button key={d} className="btn soft" onClick={()=>act("move",{index:i,direction:d})}>{d<0?<><ArrowUp/>Monter</>:<><ArrowDown/>Descendre</>}</button>)}</div>}
 {editable&&live&&!live.includes(u.id)&&<LessonForm unit={u} index={i} act={act} chapters={chapters}/>}
 {u.files.map((f,j)=><div key={f.path}><CourseFile staff title={f.title} path={f.path}/><p>{f.author} · {f.language} · {f.source}</p>
 {editable&&b.live!==b.rev&&<button className="row" onClick={()=>act("detach",{index:i,fileIndex:j})}>Retirer du brouillon</button>}</div>)}
 {editable&&<Deposit actor={work.actor} book={b.id} index={i} act={act}/>}
 </details>)}
 </section>)}
 </>
}
export function Team(){
 const [classic,openClassic]=useState(false)
 const [discipline,chooseDiscipline]=useState("")
 useEffect(()=>{if(location.hash==="#classique")openClassic(true)},[])
 const [admin,manage]=useState(false)
 const navigate=useNavigate(),cache=useQueryClient()
 const [work,set]=useState<Workspace>(),[selected,select]=useState(""),[tab,show]=useState(0),[busy,lock]=useState(false),[error,fail]=useState(""),[msg,notify]=useState("")
 const b=work?.books.find(x=>x.id===selected)
 useEffect(()=>{
 let live=true
 authClient.auth.getUser().then(async r=>{
 if(!live)return
 if(!r.data.user){void navigate({to:"/v3/connexion",replace:true});return}
 const right=await adminCall<{admin:boolean}>("access").catch(()=>null)
 if(right?.admin){if(live)manage(true);return}
 const result=await teamCall()
 if(live)set(result)
 }).catch(()=>{if(live)fail("Accès équipe indisponible. Vérifiez votre connexion ou votre affectation.")})
 const {data}=authClient.auth.onAuthStateChange(e=>{if(e==="SIGNED_OUT"&&live){manage(false);set(undefined);void navigate({to:"/v3/connexion",replace:true})}})
 return ()=>{live=false;data.subscription.unsubscribe()}
 },[navigate])
 async function act(op:string,payload:Params={}){
 if(busy)return false
 lock(true);fail("");notify("")
 let saved=false
 try{
 if(op!=="list"){
 const result=op==="subject" ? await adminCall<{id?:string}>("subject",{title:payload.title}) : await teamCall<{id?:string}>(op,{book:b?.id,rev:b?.rev,stage:b?.stage,...payload})
 saved=true
 if(op==="create"&&result.id)select(result.id)
 if(op==="subject"&&result.id){chooseDiscipline(result.id);if(work?.role==="teacher"){show(0);openClassic(true)}}
 if(op==="publish"||op==="subject")void cache.invalidateQueries({queryKey:["v3","public"]})
 }
 set(await teamCall())
 notify(op==="subject"?"Discipline ajoutée. Elle est disponible pour vos cours.":op==="reply"?"Réponse envoyée":op==="validate"?"Séance validée":op==="list"?"Tableau actualisé":op==="publish"?"Version publiée en QA":"Modification enregistrée")
 return true
 }catch(e){const detail=e instanceof Error?e.message:""
 fail(saved?"Enregistrement confirmé. Actualisez le tableau.":/^(Discipline|Version |Ajoutez |Précisez |Dépôt |Retrait |Action |Professeur |Fichier |Séance |Titre |Validation |Conversation )/.test(detail)?detail:"Opération impossible. Actualisez le tableau et vérifiez votre connexion.")
 return saved
 }finally{lock(false)}
 }
 if(admin)return <Admin/>
 const teacher=work?.role==="teacher"
 return <div className="team">
 <div className="teamHead"><div><small className="label">Espace équipe · QA</small>
 <h1>{teacher?"Mes enseignements":work?"Préparer les cours":"Espace équipe"}</h1>
 <button onClick={()=>authClient.auth.signOut({scope:"local"})}>Se déconnecter</button></div></div>
 <div className="teamBody">
 {error&&<div role="alert" className="notice">{error} <button onClick={()=>act("list")}>Actualiser</button></div>}
 {!work?!error&&<p role="status">Vérification des accès…</p>:<>
 <div className="tools">{b?<button onClick={()=>{select("");fail("");notify("")}}><ArrowLeft/>Mes cours</button>:<strong>{teacher?"Professeur":"Assistant"} · {work.books.length} cours</strong>}
 <button aria-label="Actualiser le tableau" onClick={()=>act("list")} disabled={busy}><RefreshCw/></button></div>
 <div role="status" className="teamStatus">{busy?"Enregistrement…":msg}</div>
 <fieldset disabled={busy}>
 {b?<Editor key={b.id} work={work} b={b} act={act}/>:<>
 {teacher&&<CourseChoice mode="classic" open={()=>{show(0);openClassic(true)}}/>}
 {tab===0&&<DisciplineCreation work={work} act={act}/>}
 {teacher&&tab===0&&classic&&<ClassicCreation work={work} act={act} discipline={discipline} choose={chooseDiscipline}/>}
 {teacher&&<TeacherQueue/>}
 {teacher&&<Overview teacher reviews={work.checks.length+work.books.filter(b=>b.stage==="review").length}/>}
 {teacher&&<div className="teamTabs">{[["Cours",work.books.length],["Questions",work.questions.filter(q=>!q.items?.at(-1)?.staff).length],["À valider",work.checks.length]].map(([label,n],i)=><button key={label} aria-pressed={tab===i} onClick={()=>{show(i);notify("");fail("")}}>{i===0?<BookOpen/>:i===1?<MessagesSquare/>:<ClipboardCheck/>}{label} · {n}</button>)}</div>}
 {tab===0&&<>

 {work.books.map(x=><button key={x.id} className="desk bookBtn" onClick={()=>{select(x.id);notify("");window.scrollTo(0,0)}}>
 <small className="label">{stages[x.stage]} · V{x.rev}</small>
 <h3>{x.title}</h3><span>{x.items.length} séance{x.items.length!==1?"s":""} · Ouvrir le cours →</span></button>)}</>}
 {teacher&&tab===1&&(!work.questions.length?<p className="desk">Aucune question pour l’instant.</p>:work.questions.map(q=><section className="desk" key={q.id}><small className="label">{q.name}</small><h3>{q.title}</h3>
 {q.items?.map((x,i)=><p key={i}><strong>{x.staff?"Professeur":"Famille"}</strong><br/>{x.body}</p>)}
 <form onSubmit={async e=>{e.preventDefault();const form=e.currentTarget;if(await act("reply",{id:q.id,body:new FormData(form).get("body")}))form.reset()}}>
 <label>Réponse à la famille<textarea required name="body" maxLength={4000}/></label><button className="btn full">Envoyer la réponse</button></form></section>))}
 {teacher&&tab===2&&(!work.checks.length?<p className="desk">Aucune séance terminée en attente de validation.</p>:work.checks.map(x=><section className="desk" key={x.id}><small className="label">{x.name} · V{x.version}</small><h3>{x.title}</h3><p>Terminée le {new Date(x.date).toLocaleDateString("fr-FR")}</p>
 <details><summary>Examiner la validation</summary><p>Confirmez uniquement après avoir vérifié les acquis de cet élève.</p><button className="btn full" onClick={()=>act("validate",{id:x.id,version:x.version})}>Valider les acquis</button></details></section>))}
 </>}
 </fieldset></>}
 </div></div>
}

function ClassicCreation({work,act,discipline,choose}:{work:Workspace,act:Action,discipline:string,choose:(id:string)=>void}){return <section className="desk"><h3>Cours classique</h3><form onSubmit={e=>{e.preventDefault();const f=new FormData(e.currentTarget);void act("create",{title:f.get("title"),subject:f.get("subject"),share:f.has("share")})}}>
 <label>Discipline<select name="subject" required value={discipline} onChange={e=>choose(e.target.value)}><option value="" disabled>Choisir la discipline</option>{work.subjects.map(s=><option key={s.id} value={s.id}>{s.name}</option>)}</select></label>
 <label>Livre ou méthode<input name="title" required minLength={2} maxLength={145}/></label>
 <label className="check"><input type="checkbox" name="share"/>Attribuer ce cours aux assistants actifs de la classe pilote</label>
 <button className="btn full">Créer le brouillon</button>
 </form></section>}

function DisciplineCreation({work,act}:{work:Workspace,act:Action}){
 return <details className="desk">
 <summary>＋ Ajouter une discipline</summary>
 <p>Disciplines disponibles : {work.subjects?.map(s=>s.name).join(" · ") || "Aucune"}</p>
 <form onSubmit={async e=>{
  e.preventDefault();const form=e.currentTarget;
  const title=String(new FormData(form).get("title")||"").trim();
  if(await act("subject",{title})){form.reset();form.closest("details")?.removeAttribute("open")}
 }}>
 <label>Nom de la discipline / اسم المادة<input name="title" dir="auto" required minLength={2} maxLength={120} placeholder="Ex. Tafsir du Coran, Hadiths"/></label>
 <button className="btn full">Ajouter la discipline</button>
 </form></details>
}
