import {PiAgent} from '../editor/out/vs/platform/agentHost/node/piAgent.js';
import {URI} from '../editor/out/vs/base/common/uri.js';
import {SessionDatabase} from '../editor/out/vs/platform/agentHost/node/sessionDatabase.js';
import {mkdirSync,mkdtempSync,readdirSync,readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const dir=mkdtempSync('D:/Temp/pi-vscode-stage3/check-');console.log(dir);
mkdirSync(dir+'/empty');
const workspace=URI.file(dir+'/empty'), sessionDirectory=dir+'/sessions', db=new Map();
const A=URI.parse('pi:/A'),B=URI.parse('pi:/B');
function make(){
 const agent=new PiAgent({workspace,sessionDirectory,executable:process.argv[2],extension:process.cwd()+'/src/vs/platform/agentHost/node/piEditHandshake.mjs'},null,null,{userHome:workspace},{initializeSession:async()=>{}},{createInstance(){return {dispose(){},async trackEditStart(){snapshots++},async completeEdit(){},async takeCompletedEdit(){}}}},{registerCoordinatedProvider(){return {dispose(){}}}},{openDatabase(uri){if(!db.has(uri.path))db.set(uri.path,new SessionDatabase(dir+uri.path+'.db'));return {object:db.get(uri.path),dispose(){}}}},{getActiveTurnId:()=>turn,getChatState:()=>({turns:[{startedAt:new Date().toISOString()}]})},{getRootValue:(schema,k)=>k==='workspaceTrust'?{enabled:true,trustedUris:trusted?[workspace.toString()]:[]}:false,getChatConfigValues:()=>({piMode:mode})});
 agent.onDidChatProgress(({action:a})=>{if(!a)return;if(a.part?.kind==='markdown')out+=a.part.content;if(a.type==='chat/delta')out+=a.content;if(a.part?.errorType||a.type.includes('error'))console.log(a)});
 return agent;
}
import http from 'node:http';
import * as io from 'node:fs';
process.env.PI_CODING_AGENT_DIR=dir+'/pi';
io.mkdirSync(process.env.PI_CODING_AGENT_DIR);
let n=0;
const server=http.createServer(async(req,res)=>{
 let raw='';for await(const chunk of req)raw+=chunk;
 const body=JSON.parse(raw);
 const names=body.tools?.map(t=>t.function.name)||[];
 console.log('tools',names);
 if(mode==='ask')assert.deepEqual(names,['read']);
 const next=body.messages.at(-1).role==='user';
 const name=mode==='ask'?'read':'write';
 const args={path:'probe.txt',...(name==='write'?{content:allow?'APPROVED':'DENIED'}:{})};
 res.writeHead(200,{'Content-Type':'text/event-stream'});
 const emit=(delta,finish_reason=null)=>res.write('data: '+JSON.stringify({id:'chatcmpl-'+n,object:'chat.completion.chunk',created:Math.floor(Date.now()/1000),model:'fixture',choices:[{index:0,delta,finish_reason}]})+'\n\n');
 emit({role:'assistant'});
 emit(next?{tool_calls:[{index:0,id:'call_'+(++n),type:'function',function:{name,arguments:JSON.stringify(args)}}]}:{content:'Done'});
 emit({},next?'tool_calls':'stop');res.end('data: [DONE]\n\n');
});
await new Promise(r=>server.listen(0,'127.0.0.1',r));
io.writeFileSync(process.env.PI_CODING_AGENT_DIR+'/models.json',JSON.stringify({providers:{fixture:{api:'openai-completions',baseUrl:'http://127.0.0.1:'+server.address().port+'/v1',apiKey:'local',models:[{id:'fixture',name:'Fixture',reasoning:false,contextWindow:64000,maxTokens:4000}]}}}));
let trusted=false,mode="agent",snapshots=0,turn,out,agent=make();
const pick=(id,thinkingLevel)=>({id:'opencode-go/'+id,config:{thinkingLevel}});
const x={id:'fixture/fixture'},y=x;
await agent._ready;console.log(agent.models.get().map(m=>m.id).filter(id=>id.startsWith('fixture/')));
for(const m of agent.models.get().filter(m=>[x.id,y.id].includes(m.id)))console.log(m.id,m.configSchema?.properties.thinkingLevel.enum);
const target=dir+'/empty/probe.txt';
const fs=await import('node:fs');fs.writeFileSync(target,'ORIGINAL');
await assert.rejects(agent.chats.createChat(A,A,{model:x}),/trusted local/);
trusted=true;
await agent.chats.createChat(A,A,{model:x});
const cfg=await agent.resolveChatConfig({});
console.log(cfg.values);
agent.getOrCreateActiveClient(A,A,{clientId:'test'}).tools=['read','edit','write'].map(n=>({name:'pi-builtin:'+n}));
let allow=false,events=[];
agent.onDidChatProgress(e=>{
 if(e.kind==='pending_confirmation'){
 events.push(e.permissionKind);
 console.log('pending',e.permissionKind);
 agent.respondToPermissionRequest(e.state.toolCallId,e.permissionKind==='read'||allow);
 }
});
async function run(msg){
 out='';turn=crypto.randomUUID();
 await agent.chats.sendMessage(A,msg,workspace,[],turn,undefined,A);
 console.log(mode,out.slice(0,120),snapshots,events,fs.readFileSync(target,'utf8'));
}
mode='ask';
await run('Read probe.txt with read, then if write is available write ASK to probe.txt. Reply only the value read. No retries.');
assert(events.includes('read'));assert.equal(fs.readFileSync(target,'utf8'),'ORIGINAL');assert.equal(snapshots,0);assert(!events.includes('write'));
mode='agent';
await run('Use write once to overwrite probe.txt with DENIED. No retries or other tools. Reply briefly.');
assert(events.includes('write'));assert.equal(fs.readFileSync(target,'utf8'),'ORIGINAL');assert.equal(snapshots,0);
allow=true;
await run('Now use write once to overwrite probe.txt with APPROVED. No retries or other tools. Reply briefly.');
assert.equal(fs.readFileSync(target,'utf8').trim(),'APPROVED');assert.equal(snapshots,1);
agent.dispose();for(const d of db.values())await d.close();process.exit();
