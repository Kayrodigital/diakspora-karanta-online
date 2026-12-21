type Occurrence = {id:string;series?:string|null;start:string;end:string;status:string;title:string};
export const directId=(s:Occurrence)=>s.series || s.id;
export function directUrl(s:Occurrence) {
  return new URL("/v3/classe#direct="+directId(s),window.location.origin).href;
}
export function upcomingSeries<T extends Occurrence>(lessons:T[],s:Occurrence,now:number) {
  return lessons.filter(x=>directId(x)===directId(s)&&["scheduled","rescheduled","live"].includes(x.status)&&Date.parse(x.end)>now)
    .sort((a,b)=>Date.parse(a.start)-Date.parse(b.start));
}
export function directTarget(hash:string) {
  return /^#direct=([a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12})$/.exec(hash)?.[1];
}
function escapeText(s:string) {return s.replace(/[\r\n]/g," ").replace(/[\\;,]/g,"\\$&")}
export function calendarData(lessons:Occurrence[]) {
  const stamp = (date:string) => new Date(date).toISOString().replace(/[-:]/g,"").split(".")[0]+"Z";
  return ["BEGIN:VCALENDAR","VERSION:2.0","PRODID:-//Diakspora Karanta//Classes//FR",
    ...lessons.flatMap(s=>[
      "BEGIN:VEVENT","UID:"+s.id+"@karanta.qa","DTSTAMP:"+stamp(new Date().toISOString()),
      "DTSTART:"+stamp(s.start),"DTEND:"+stamp(s.end),"SUMMARY:"+escapeText(s.title),
      "URL:"+directUrl(s),"DESCRIPTION:"+escapeText("Ouvrir mon cours Karanta "+directUrl(s)),
      "BEGIN:VALARM","TRIGGER:-PT15M","ACTION:DISPLAY","DESCRIPTION:Cours Karanta dans 15 minutes","END:VALARM","END:VEVENT",
    ]),"END:VCALENDAR",""].join("\r\n");
}
