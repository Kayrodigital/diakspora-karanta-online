import {useState} from "react";
import {calendar,type Group,type Meeting} from "./platform/classes";
import {directUrl,upcomingSeries} from "./platform/liveLinks";

export function ShareLive({s,g,teacher,now}:{s:Meeting;g:Group;teacher:boolean;now:number}){
  const [feedback,setFeedback]=useState("");
  const series=upcomingSeries(g.lessons,s,now);
  if(series[0]?.id!==s.id || !s.hasLink)return null;
  const url=directUrl(s);
  const zone=s.zone||"Europe/Paris";
  const date=new Date(s.start).toLocaleString("fr-FR",{timeZone:zone,dateStyle:"full",timeStyle:"short"});
  const invitation=["Bonjour,", "Votre cours « "+s.title+" » avec la classe "+g.name+".",
    "Prochaine séance : "+date+" ("+zone+").",
    s.series?"Gardez ce lien pour toutes les séances.":"Voici votre lien d’accès.",
    url,"Connectez-vous à Karanta. La salle ouvre 15 minutes avant le cours.","À bientôt !"].join("\n");
  async function copy(value:string){
    try{await navigator.clipboard.writeText(value);setFeedback("Copié. Vous pouvez coller le texte dans votre message.")}
    catch{setFeedback("Sélectionnez le texte ci-dessous et copiez-le.")}
  }
  return <section className="series-share">
    <strong>{s.series?"Lien unique pour la série":"Lien du cours"}</strong>
    <p>{s.series?series.length+" séance(s) à venir. ":""}L’accès reste réservé aux personnes autorisées.</p>
    <button className="btn soft" onClick={()=>copy(url)}>Copier le lien Karanta</button>
    {teacher&&<>
      <button className="btn" onClick={()=>copy(invitation)}>Copier l’invitation WhatsApp ou e-mail</button>
      {!g.members.length&&<p>La classe est vide. Ajoutez vos élèves dans l’onglet Élèves.</p>}
      <small>En test, partagez cette invitation vous-même. Les e-mails automatiques sont désactivés.</small>
    </>}
    {feedback&&<p role="status">{feedback}</p>}
    <details open={feedback.startsWith("Sélectionnez")||undefined}>
      <summary>{teacher?"Voir l’invitation":"Afficher le lien"}</summary>
      <textarea aria-label="Lien Karanta" readOnly rows={teacher?7:2} value={teacher?invitation:url} onFocus={e=>e.target.select()}/>
    </details>
    {s.series&&series.length>1&&<button className="btn soft" onClick={()=>calendar(s,series)}>Ajouter toute la série à mon agenda</button>}
  </section>
}
