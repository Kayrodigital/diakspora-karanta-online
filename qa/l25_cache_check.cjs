// Service worker: aucune piste, URL signée ni page authentifiée dans le cache.
const fs=require("node:fs"),vm=require("node:vm"),assert=require("node:assert/strict");
const handlers={};let installed;
vm.runInNewContext(fs.readFileSync("public/v3/sw.js","utf8"),{
 self:{location:{origin:"https://preview.example"},addEventListener:(name,fn)=>handlers[name]=fn},
 caches:{open:async()=>({addAll:async(files)=>{installed=[...files]}})},URL,Response,
});
(async()=>{
 let promise;handlers.install({waitUntil:p=>promise=p});await promise;
 assert(installed.every(path=>/^\/v3\/(offline\.html|icon-\d+\.png|media\/(logo|I05)\.webp)$/.test(path)));
 for(const [url,auth] of [
  ["https://preview.example/v3/media/majliss-demo-1.mp3",false],
  ["https://preview.example/v3/media/I05.webp?token=private",false],
  ["https://preview.example/v3/media/I05.webp",true],
  ["https://wtwrxxuqdvtfkkeimird.supabase.co/storage/v1/object/sign/majliss-ingestion/test",false],
  ["https://preview.example/v3/majliss?recording=test",false]
 ]){
  let intercepted=false;
  handlers.fetch({request:{method:"GET",url,mode:"cors",headers:{has:(name)=>auth&&name==="authorization"}},respondWith:()=>{intercepted=true}});
  assert(!intercepted,url);
 }
 console.log("PASS : cache limité aux ressources publiques statiques");
})().catch(err=>{console.error(err.message);process.exit(1)});
