// Service worker: future push payload is generic, never includes private data
// and only opens the same-origin space. No subscription/sending/logging.
const fs=require("node:fs"),vm=require("node:vm"),assert=require("node:assert/strict");
const handlers={},shown=[],opened=[],navigated=[];
const origin="https://preview.example";
const self={
 location:{origin}, addEventListener:(name,fn)=>handlers[name]=fn,
 registration:{showNotification:async(title,opts)=>shown.push({title,opts})},
 clients:{
  matchAll:async()=>[
   {url:"https://other.example/v3/espace",navigate:async()=>assert.fail("cross-origin navigation")},
   {url:origin+"/other",navigate:async()=>assert.fail("outside scope")},
   {url:origin+"/v3/apprendre",navigate:async(url)=>{navigated.push(url);return {focus:async()=>{}}}},
  ],
  openWindow:async url=>opened.push(url),
 },
};
vm.runInNewContext(fs.readFileSync("public/v3/sw.js","utf8"),{self,URL,Response});
(async()=>{
 async function deliver(payload){let p;handlers.push({data:{json:()=>payload},waitUntil:v=>p=v});await p;}
 await deliver({kind:"karanta-inbox",version:1,body:"Nom privé",url:"https://evil.example"});
 await deliver({kind:"other",version:1});
 assert.equal(shown.length,0);
 await deliver({kind:"karanta-inbox",version:1});
 assert.equal(shown.length,1);
 assert.equal(shown[0].title,"Karanta");
 assert.equal(shown[0].opts.body,"Une notification vous attend dans votre espace.");
 assert.equal(shown[0].opts.data.kind,"karanta-inbox");
 assert.equal(Object.keys(shown[0].opts.data).length,1);
 let p;let closed=false;
 handlers.notificationclick({notification:{tag:"karanta-inbox",data:{kind:"karanta-inbox",url:"https://evil.example"},close:()=>closed=true},waitUntil:v=>p=v});
 await p;assert.equal(closed,true);assert.deepEqual(navigated,[origin+"/v3/espace"]);assert.equal(opened.length,0);
 self.clients.matchAll=async()=>[];
 handlers.notificationclick({notification:{tag:"karanta-inbox",data:{kind:"karanta-inbox"},close:()=>{}},waitUntil:v=>p=v});
 await p;assert.deepEqual(opened,[origin+"/v3/espace"]);
 console.log("PASS : payload générique, rejet des données supplémentaires, navigation même origine");
})().catch(err=>{console.error(err);process.exit(1)});
