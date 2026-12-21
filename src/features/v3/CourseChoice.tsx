import { BookOpen, Video } from "lucide-react";
import "./liveScheduleForm.css";
export function CourseChoice({mode,open}:{mode:"classic"|"live";open:()=>void}){
  return <section className="desk course-choice">
    <h2>Créer un cours</h2>
    <div>
      {(["classic","live"] as const).map(x=>{
        const body=x==="classic"?<><BookOpen/><strong>Cours classique</strong><span>Leçons, vidéos et documents</span></>:<><Video/><strong>Cours en direct</strong><span>Zoom ou Google Meet · une fois ou chaque semaine</span></>;
        return x===mode?<button key={x} type="button" onClick={open}>{body}</button>:
        <a key={x} href={x==="classic"?"/v3/equipe#classique":"/v3/classe#planifier"}>{body}</a>
      })}
    </div>
  </section>
}
