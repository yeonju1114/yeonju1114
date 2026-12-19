const {chromium}=require('playwright');
const out='/home/user/theme-work/test';
(async()=>{const b=await chromium.launch();
const c=await b.newContext({viewport:{width:1440,height:1000},permissions:['clipboard-read','clipboard-write']});
const p=await c.newPage();const errs=[];p.on('pageerror',e=>{if(!/_WidgetManager/.test(e.message))errs.push(e.message)});
await p.route('**/*',r=>{r.request().url().startsWith('file:')?r.continue():r.abort()});
await p.goto('file:///home/user/theme-work/v5/test_tools.html#bytes');await p.waitForTimeout(1200);
let pass=0,fail=0;
function ok(name,cond,extra){if(cond){pass++;console.log('PASS',name);}else{fail++;console.log('FAIL',name,extra===undefined?'':JSON.stringify(extra));}}
const T=id=>p.textContent('#tb-'+id);
async function open(id){await p.evaluate(h=>{location.hash=h},id);await p.waitForTimeout(250);}
const chip=async(id,label)=>{await p.click(`#tool-${id} .tbx-chip:text-is("${label}")`);await p.waitForTimeout(150);};
ok('app enhanced',await p.$eval('#toolbox-app',e=>e.getAttribute('data-ux')==='1'));
ok('chips on each preset tool',(await p.$$eval('.tbx-panel',ps=>ps.filter(x=>x.querySelector('.tbx-chips')).map(x=>x.id))).length===9,await p.$$eval('.tbx-panel',ps=>ps.filter(x=>x.querySelector('.tbx-chips')).map(x=>x.id)));
// bytes
await open('bytes');await chip('bytes','4 GB');
ok('bytes 4 GB -> MB 4,096.00',(await T('bytes-mb'))==='4,096.00',await T('bytes-mb'));
ok('bytes 4 GB -> unit select = GB',await p.$eval('#tb-bytes-u',e=>e.value)==='GB');
// copy all
await p.click('#tool-bytes .tbx-mini');await p.waitForTimeout(250);
const clip=await p.evaluate(()=>navigator.clipboard.readText());
ok('copy-all has MB line',/MB: 4,096\.00/.test(clip)&&/GB: 4\.0000/.test(clip),clip.slice(0,80));
await p.screenshot({path:out+'/t_bytes.png'});
// time
await open('time');await chip('time','1 시간');ok('time 1h -> 3,600.00 s',(await T('time-s'))==='3,600.00',await T('time-s'));
// usage
await open('usage');await chip('usage','90% 경계');ok('usage 90/100 -> 90.0%',(await T('usage-p'))==='90.0%',await T('usage-p'));
// jvm
await open('jvm');await chip('jvm','RAM 16 GB');ok('jvm 16GB -> Xmx 9830m',(await T('jvm-xmx'))==='9830m',await T('jvm-xmx'));
// ports
await open('ports');await chip('ports','tomcat');ok('ports tomcat -> rows',(await p.$$('#tb-ports-t tr')).length>0,await T('ports-n'));
// cidr
await open('cidr');await chip('cidr','10.0.0.0/8');ok('cidr /8 hosts 16,777,214',(await T('cidr-hosts'))==='16,777,214',await T('cidr-hosts'));
// chmod
await open('chmod');await chip('chmod','755');ok('chmod 755',(await T('chmod-cmd'))==='chmod 755 FILE',await T('chmod-cmd'));
ok('chmod boxes follow',await p.$eval('#tb-chmod-ux',e=>e.checked)===true);
// cron
await open('cron');await chip('cron','평일 09:00');ok('cron weekday 09:00',/09:00/.test(await T('cron-d'))&&/월/.test(await T('cron-d')),await T('cron-d'));
// cert
await open('cert');await chip('cert','날짜 예시');ok('cert date example -> days shown',/days/.test(await T('cert-days')),await T('cert-days'));
// cmd (theme already has one task dropdown)
await open('cmd');
const nopt=await p.$$eval('#tb-cmd-pick option',o=>o.length);ok('cmd single task select present',nopt>=3,nopt);
ok('cmd copy-all button',(await p.$$eval('#tool-cmd .tbx-mini',b=>b.map(x=>x.textContent))).includes('결과 전체 복사'),await p.$$eval('#tool-cmd .tbx-mini',b=>b.map(x=>x.textContent)));
// original features still work
await open('epoch');await p.click('#tb-epoch-now');await p.waitForTimeout(150);ok('epoch now button still works',/^\d{4}-/.test(await T('epoch-kst')),await T('epoch-kst'));
await open('encode');ok('encode still works',(await T('enc-o')).length>5,await T('enc-o'));
await p.screenshot({path:out+'/t_encode.png'});
console.log(`\n${pass} passed, ${fail} failed | page errors:`,errs);
await b.close()})();
