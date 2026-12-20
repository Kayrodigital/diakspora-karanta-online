import {authClient} from "./client"
export type Asset={path:string,title:string,source:string,author:string,language:string}
export type Unit={id:string,title:string,chapter:string,summary:string,files:Asset[]}
export type BookDraft={id:string,title:string,subject:string,stage:"draft"|"review"|"changes"|"approved"|"published",rev:number,live:number,items:Unit[],reason?:string}
export type Workspace={actor:string,role:"teacher"|"assistant",publisher:boolean,subjects:{id:string,name:string}[],books:BookDraft[],checks:{id:string,name:string,title:string,date:string,version:number}[],questions:{id:string,name:string,title:string,items:{body:string,staff:boolean}[]}[]}
export type Params=Record<string,unknown>
export type Action=(op:string,payload?:Params)=>Promise<boolean>
export async function teamCall<T=Workspace>(op="list",payload:Params={}){
 const client=authClient as unknown as {rpc:(name:"qa_team_v3",args:{op:string,payload:Params})=>Promise<{data:T,error:null|{message:string}}>}
 const {data,error}=await client.rpc("qa_team_v3",{op,payload})
 if(error)throw new Error(error.message)
 return data
}
export const stages={draft:"Brouillon",review:"À relire",changes:"À corriger",approved:"Approuvé",published:"Publié"}
