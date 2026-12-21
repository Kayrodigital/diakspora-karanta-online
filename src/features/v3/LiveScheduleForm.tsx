import { useState } from "react";
import { localInput, type Act, type Meeting, type Group } from "./platform/classes";
import { meetingLink, meetingProvider, type MeetingProvider } from "./platform/meetingLink";
import "./liveScheduleForm.css";

const providers = {
  meet: { name: "Google Meet", website: "https://meet.google.com/" },
  zoom: { name: "Zoom", website: "https://zoom.us/meeting/schedule" },
  teams: { name: "Microsoft Teams", website: "https://teams.microsoft.com/" },
};

const labels = {
  fr: {
    create: "Planifier un direct",
    edit: "Modifier le direct",
    title: "Titre du cours",
    time: "Date et heure",
    duration: "Durée en minutes",
    provider: "Outil de visioconférence",
    link: "Lien de la salle",
    paste: "Collez un lien ou le message Zoom / Meet reçu par WhatsApp.",
    room: "Ouvrir",
    invalid: "Collez un lien Zoom, Google Meet ou Teams valide.",
    mismatch: "Le lien et l’outil choisi ne correspondent pas.",
    required: "Collez le lien à conserver ou un nouveau lien avant d’enregistrer.",
    help: "Utilisez une salle privée avec contrôle d’admission. L’accès des élèves reste géré dans Karanta.",
    task: "Consigne du devoir audio (facultatif)",
    save: "Planifier le direct",
    update: "Enregistrer les modifications",
    busy: "Enregistrement…",
  },
  ar: {
    create: "جدولة درس مباشر",
    edit: "تعديل الدرس المباشر",
    title: "عنوان الدرس",
    time: "تاريخ الدرس ووقته",
    duration: "المدة بالدقائق",
    provider: "برنامج الاجتماع",
    link: "رابط الاجتماع",
    paste: "ألصق الرابط أو رسالة Zoom أو Google Meet من واتساب.",
    room: "فتح",
    invalid: "ألصق رابطًا صحيحًا للاجتماع.",
    mismatch: "الرابط لا يطابق البرنامج الذي اخترته.",
    required: "ألصق الرابط الحالي أو رابطًا جديدًا قبل الحفظ.",
    help: "استخدم غرفة خاصة واسمح بالدخول للمشاركين. يحدد كارنتا من يمكنه الانضمام.",
    task: "تعليمات الواجب الصوتي (اختياري)",
    save: "جدولة الدرس",
    update: "حفظ التعديلات",
    busy: "جارٍ الحفظ…",
  },
};

function readLanguage(): "fr" | "ar" {
  try {
    return typeof window !== "undefined" &&
      window.localStorage.getItem("karanta:live-language") === "ar" ? "ar" : "fr";
  } catch {
    return "fr";
  }
}

export function LiveScheduleForm({ act, session, groups }: { act: Act; session?: Meeting; groups?: Group[] }) {
  const [weekly,setWeekly]=useState(false);
  const [count,setCount]=useState(12);
  const [date,setDate]=useState(session ? localInput(session.start) : "");
  const zone=Intl.DateTimeFormat().resolvedOptions().timeZone || "Europe/Paris";
  const [language, setLanguage] = useState(readLanguage);
  const [provider, setProvider] = useState<MeetingProvider | "">(
    session?.link && meetingLink(session.link) ? meetingProvider(session.link) : "",
  );
  const [error, setError] = useState<keyof typeof labels.fr>();
  const [saving, setSaving] = useState(false);
  const t = labels[language];
  const ar=language==="ar";
  const first=new Date(date);
  const last=new Date(date);
  last.setDate(last.getDate()+7*(count-1));

  return (
    <details open={groups ? true : undefined} className="desk karanta-live-form" lang={language} dir={language === "ar" ? "rtl" : "ltr"}>
      <summary>{session ? t.edit : t.create}</summary>
      <form onSubmit={async (event) => {
        event.preventDefault();
        if (saving) return;
        const form = event.currentTarget;
        const data = Object.fromEntries(new FormData(form));
        const rawLink = String(data.link ?? "").trim();
        const link = meetingLink(rawLink);
        if (!link && (rawLink || !session || session.series)) return setError("invalid");
        if (!link && session?.hasLink) return setError("required");
        if (link && provider && meetingProvider(link) !== provider) return setError("mismatch");
        setError(undefined);
        setSaving(true);
        try {
          const all=data.scope==="future";
          if (await act(session ? all ? "edit_series" : "reschedule" : "plan", {
            ...(groups?{group:data.group}:{}),
            zone, count: weekly ? count : 1,
            title: data.title,
            minutes: data.minutes,
            task: data.task,
            link: link ?? "",
            lesson: session?.id,
            start: new Date(String(data.start)).toISOString(),
          })) {
            if (!session) {
              form.reset();
              setProvider("");setWeekly(false);setDate("");setCount(12);
            }
            form.closest("details")?.removeAttribute("open");
          }
        } finally {
          setSaving(false);
        }
      }}>
        <label>
          <span lang="fr">Langue</span> / <span lang="ar">اللغة</span>
          <select value={language} onChange={(event) => {
            const next = event.target.value === "ar" ? "ar" : "fr";
            setLanguage(next);
            try {
              window.localStorage.setItem("karanta:live-language", next);
            } catch {
              // The preference remains active in this form when storage is disabled.
            }
          }}>
            <option value="fr">Français</option>
            <option value="ar" lang="ar">العربية</option>
          </select>
        </label>
        {groups&&<label>{ar?"الفصل":"Classe"}<select name="group" defaultValue={groups.length===1 ? groups[0].id : ""} required>
          <option value="" disabled>{ar?"اختر الفصل":"Choisir la classe"}</option>
          {groups.map(g=><option key={g.id} value={g.id}>{g.name} · {g.members.length} {ar?"طالب":"élève(s)"}</option>)}
        </select></label>}
        {session?.series && Date.parse(session.start)>Date.now() && <label>{ar?"ماذا تريد أن تعدّل؟":"Modifier"}
          <select name="scope"><option value="one">{ar?"هذا الدرس فقط":"Cette séance uniquement"}</option>
          <option value="future">{ar?"هذا الدرس والدروس التالية":"Cette séance et les suivantes"}</option></select>
        </label>}
        {!session && <label>{t.title}<input name="title" dir="auto" required minLength={2} maxLength={180} /></label>}
        <label>{t.time}
          <input name="start" type="datetime-local" required value={date} onChange={e=>setDate(e.target.value)} />
        </label>
        <small>{ar?"التوقيت المحلي":"Heure locale"} · {zone}</small>
        {!session&&<>
          <label className="check"><input type="checkbox" checked={weekly} onChange={e=>setWeekly(e.target.checked)}/>
            {ar?"كل أسبوع في نفس الوقت":"Répéter chaque semaine à la même heure"}</label>
          {weekly&&<>
            <label>{ar?"عدد الدروس":"Nombre de séances"}
              <input type="number" min={2} max={52} required value={count||""} onChange={e=>setCount(Number(e.target.value))}/>
            </label>
            {date&&count>=2&&count<=52&&<p className="task24">
              {ar?"كل أسبوع يوم":"Chaque"} {first.toLocaleDateString(ar?"ar":"fr-FR",{weekday:"long"})} {ar?"الساعة":"à"} {first.toLocaleTimeString(ar?"ar":"fr-FR",{hour:"2-digit",minute:"2-digit"})}
              {" · "}{ar?"حتى":"jusqu’au"} {last.toLocaleDateString(ar?"ar":"fr-FR",{day:"numeric",month:"long",year:"numeric"})}
            </p>}
          </>}
        </>}
        <label>{t.duration}
          <input name="minutes" type="number" min={10} max={240} required defaultValue={
            session ? Math.round((Date.parse(session.end) - Date.parse(session.start)) / 60000) : 60
          } />
        </label>
        <label>{t.provider}
          <select value={provider} onChange={(event) => {
            const next = event.target.value;
            if (next === "meet" || next === "zoom" || next === "teams" || next === "") setProvider(next);
            setError(undefined);
          }}>
            <option value="">{language === "ar" ? "اختر البرنامج" : "Choisir un outil"}</option>
            <option value="meet">Google Meet</option>
            <option value="zoom">Zoom</option>
            {session && <option value="teams">Microsoft Teams</option>}
          </select>
        </label>
        {provider && <a className="btn soft" href={providers[provider].website} target="_blank" rel="noopener noreferrer">
          {t.room} {providers[provider].name} ↗
        </a>}
        {weekly&&<p>{ar?"أنشئ اجتماعًا متكررًا في Zoom أو Google Meet، ثم ألصق الرابط مرة واحدة.":"Créez une réunion récurrente chez Zoom ou Meet, puis collez son lien une seule fois."}</p>}
        <label>{t.link}
          <textarea name="link" required={!session || session.hasLink} dir="auto" rows={2} maxLength={4000} defaultValue={session?.link ?? ""}
            onChange={() => setError(undefined)} placeholder={t.paste} />
        </label>
        <p>{t.help}</p>
        {!session && <label>{t.task}<textarea name="task" dir="auto" maxLength={1500} /></label>}
        {error && <p role="alert">{t[error]}</p>}
        <button className="btn full" type="submit" disabled={saving}>
          {saving ? t.busy : session ? t.update : weekly ? (ar?"جدولة الدروس":"Programmer les "+count+" séances") : t.save}
        </button>
      </form>
    </details>
  );
}
