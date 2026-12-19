const {chromium}=require('playwright');const out='/home/user/theme-work/test';
let pass=0,fail=0;function ok(n,c,x){if(c){pass++;console.log('PASS',n)}else{fail++;console.log('FAIL',n,x===undefined?'':JSON.stringify(x))}}
const URL='file:///home/user/theme-work/v5/test_tools.html';
(async()=>{const b=await chromium.launch();
const c=await b.newContext({viewport:{width:1440,height:1000},permissions:['clipboard-read','clipboard-write']});
const errs=[];const mk=async()=>{const p=await c.newPage();p.on('pageerror',e=>{if(!/_WidgetManager/.test(e.message))errs.push(e.message)});await p.route('**/*',r=>{r.request().url().startsWith('file:')?r.continue():r.abort()});return p};
let p=await mk();await p.goto(URL);await p.waitForTimeout(1200);
ok('ux2 applied',await p.$eval('#toolbox-app',e=>e.getAttribute('data-ux2')==='1'));
ok('find box first in list',await p.$eval('.tbx-list',l=>l.firstElementChild.className==='tbx-find'));
const vis=()=>p.$$eval('.tbx-item[data-id]',a=>a.filter(x=>x.offsetParent).map(x=>x.dataset.id));
ok('all 15 visible initially',(await vis()).length===15,await vis());
await p.fill('#tbx-q','메모리');ok('"메모리" -> jvm/linux/aix',JSON.stringify(await vis())==='["jvm","linux","aix"]',await vis());
const grps=await p.$$eval('.tbx-grp',g=>g.filter(x=>x.offsetParent).length);ok('only matching group header shown',grps===1,grps);
ok('쉬어가기 hidden while filtering',await p.$$eval('.tbx-sec',s=>s.every(x=>!x.offsetParent)));
await p.fill('#tbx-q','인증서');ok('"인증서" -> cert,cmd',JSON.stringify(await vis())==='["cert","cmd"]',await vis());
await p.fill('#tbx-q','jks');ok('"jks" -> cmd',JSON.stringify(await vis())==='["cmd"]',await vis());
await p.fill('#tbx-q','zzzz');ok('no match message',await p.$eval('.tbx-none',e=>!e.hidden&&!!e.offsetParent));
await p.fill('#tbx-q','포트');await p.press('#tbx-q','Enter');await p.waitForTimeout(300);
ok('Enter opens first match (ports)',await p.evaluate(()=>location.hash)==='#ports'&&await p.$eval('#tool-ports',e=>!!e.offsetParent));
await p.focus('#tbx-q');await p.press('#tbx-q','Escape');ok('Esc clears',(await vis()).length===15&&await p.$eval('#tbx-q',e=>e.value==='')); 
await p.screenshot({path:out+'/v51_d_find.png'});
// keyboard digits typed into find box must not jump tools
await p.fill('#tbx-q','');await p.type('#tbx-q','7');await p.waitForTimeout(200);ok('digit in find box does not open tool',await p.evaluate(()=>location.hash)==='#ports');
await p.fill('#tbx-q','');
// recent
await p.click('.tbx-item[data-id="cidr"]');await p.waitForTimeout(300);
await p.click('.tbx-item[data-id="epoch"]');await p.waitForTimeout(400);
const st=await p.evaluate(()=>JSON.parse(localStorage.getItem('bgtb.v1')));ok('recent stored',st.last==='epoch'&&st.recent[0]==='epoch'&&st.recent.includes('cidr'),st);
ok('recent chips rendered',(await p.$$eval('.tbx-rec a',a=>a.map(x=>x.textContent))).slice(0,2).join()==='epoch,cidr');
ok('epoch auto-filled now',await p.$eval('#tool-epoch .tbx-in',e=>/^\d{10,13}$/.test(e.value)),await p.$eval('#tool-epoch .tbx-in',e=>e.value));
await p.click('.tbx-rec a:text-is("cidr")');await p.waitForTimeout(300);ok('recent chip opens tool',await p.$eval('#tool-cidr',e=>!!e.offsetParent));
// share link
await p.fill('#tb-cidr-v','172.16.5.9/20');await p.waitForTimeout(200);
const hosts=await p.textContent('#tb-cidr-n').catch(()=>null);
const lb=await p.$('#tool-cidr .tbx-link');ok('share button exists',!!lb);
await lb.click();await p.waitForTimeout(300);const url=await p.evaluate(()=>navigator.clipboard.readText());
ok('share url has param+hash',/\?cidr-v=172\.16\.5\.9%2F20#cidr$/.test(url),url);
ok('copy-all still first button',await p.$eval('#tool-cidr .tbx-mini',e=>e.textContent)==='결과 전체 복사');
await p.screenshot({path:out+'/v51_d_cidr.png'});
// open shared link in fresh page
const p2=await mk();await p2.goto(url);await p2.waitForTimeout(1300);
ok('shared link restores input',await p2.$eval('#tb-cidr-v',e=>e.value)==='172.16.5.9/20');
const outs1=await p.$$eval('#tool-cidr .tbx-out .v',v=>v.map(x=>x.textContent).join('|'));
const outs2=await p2.$$eval('#tool-cidr .tbx-out .v',v=>v.map(x=>x.textContent).join('|'));
ok('shared link reproduces results',outs1===outs2&&outs1.length>0,[outs1.slice(0,80),outs2.slice(0,80)]);
ok('shared link opens cidr',await p2.$eval('#tool-cidr',e=>!!e.offsetParent));
// last tool reopened on desktop when no hash
const p3=await mk();await p3.goto(URL);await p3.waitForTimeout(1300);
ok('desktop no-hash reopens last tool (cidr)',await p3.$eval('#tool-cidr',e=>!!e.offsetParent));
// mobile
const m=await b.newContext({viewport:{width:390,height:844},isMobile:true,hasTouch:true,deviceScaleFactor:1});
const pm=await m.newPage();pm.on('pageerror',e=>{if(!/_WidgetManager/.test(e.message))errs.push(e.message)});await pm.route('**/*',r=>{r.request().url().startsWith('file:')?r.continue():r.abort()});
await pm.goto(URL);await pm.waitForTimeout(1300);
const qh=await pm.$eval('#tbx-q',e=>[e.getBoundingClientRect().height,getComputedStyle(e).fontSize]);ok('mobile find 44px/16px',qh[0]>=44&&qh[1]==='16px',qh);
const h0=await pm.$eval('.tbx-list',e=>e.scrollHeight);await pm.fill('#tbx-q','권한');const h1=await pm.$eval('.tbx-list',e=>e.scrollHeight);
ok('mobile filter shrinks list',h1<h0/4,[h0,h1]);
ok('mobile no h-overflow',await pm.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
await pm.screenshot({path:out+'/v51_m_find.png'});
const small=await p.$$eval('.tbx-find *, .tbx-link',e=>e.filter(x=>x.offsetParent&&parseFloat(getComputedStyle(x).fontSize)<12).length);ok('no font <12px in new UI',small===0,small);
console.log(`\n${pass} passed, ${fail} failed | page errors:`,errs);await b.close();})();
