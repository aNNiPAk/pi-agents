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
 const agent=new PiAgent({workspace,sessionDirectory,executable:process.argv[2],extension:process.cwd()+'/src/vs/platform/agentHost/node/piEditHandshake.mjs'},null,null,{userHome:workspace},{initializeSession:async()=>{}},{createInstance(){return {dispose(){}}}},{registerCoordinatedProvider(){return {dispose(){}}}},{openDatabase(uri){if(!db.has(uri.path))db.set(uri.path,new SessionDatabase(dir+uri.path+'.db'));return {object:db.get(uri.path),dispose(){}}}},{getActiveTurnId:()=>turn,getChatState:()=>({turns:[{startedAt:new Date().toISOString()}]})},{getRootValue:()=>({enabled:true,trustedUris:[workspace.toString()]}),getChatConfigValues:()=>({})});
 agent.onDidChatProgress(({action:a})=>{if(a.part?.kind==='markdown')out+=a.part.content;if(a.type==='chat/delta')out+=a.content;if(a.part?.errorType||a.type.includes('error'))console.log(a)});
 return agent;
}
let turn,out,agent=make();
const pick=(id,thinkingLevel)=>({id:'opencode-go/'+id,config:{thinkingLevel}});
const x=pick('deepseek-v4.1-flash','low'),y=pick('qwen3.8-flash','high');
await agent._ready;
for(const m of agent.models.get().filter(m=>[x.id,y.id].includes(m.id)))console.log(m.id,m.configSchema?.properties.thinkingLevel.enum);
async function send(c,msg){
 out='';turn=crypto.randomUUID();console.log(c.path,agent.chats.getModel(c,c));
 await agent.chats.sendMessage(c,msg,workspace,[],turn,undefined,c);
 console.log('output',out);assert.equal(out.trim(),c===A?'SKY417':'RIVER62');
 for(const file of readdirSync(sessionDirectory).filter(f=>f.endsWith('.jsonl'))){
 const entries=readFileSync(sessionDirectory+'/'+file,'utf8').trim().split('\n').map(l=>JSON.parse(l));
 console.log(file,entries.filter(e=>e.type==='thinking_level_change'||e.message?.role==='assistant').map(e=>e.thinkingLevel??[e.message.model,e.message.content.filter(t=>t.type==='text').map(t=>t.text).join('').slice(0,60),e.message.stopReason]));
 }
}
await agent.chats.createChat(A,A,{model:x});
await agent.chats.createChat(B,B,{model:x});
await send(A,'Remember the code SKY417. Reply only SKY417.');
await assert.rejects(agent.chats.changeModel(A,pick(x.id.split('/')[1],'invalid'),A),/supported reasoning/);
assert.deepEqual(agent.chats.getModel(A,A),x);
await agent.chats.changeModel(A,pick('deepseek-v4.1-flash','high'),A);
await send(A,'Repeat only the code from my first message.');
await agent.chats.changeModel(A,y,A);
await send(A,'Repeat only the code from my first message.');
await send(B,'Reply with only RIVER62.');
agent.dispose();for(const d of db.values())await d.close();db.clear();agent=make();
for(const [c,m] of [[A,y],[B,x]]){assert.deepEqual((await agent.getChatMetadata(c,c)).model,m);console.log('restored',c.path,m)}
await send(A,'Reply only with the original code again.');
agent.dispose();for(const d of db.values())await d.close();process.exit();
