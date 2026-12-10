const {chromium}=require('playwright');
const out='/home/user/theme-work/test';
(async()=>{const b=await chromium.launch();
const c=await b.newContext({viewport:{width:1440,height:1000},permissions:['clipboard-read','clipboard-write']});
const p=await c.newPage();const errs=[];p.on('pageerror',e=>{if(!/_WidgetManager/.test(e.message))errs.push(e.message)});
await p.route('**/*',r=>{r.request().url().startsWith('file:')?r.continue():r.abort()});
await p.goto('file:///home/user/theme-work/test/tools_p.html#bytes');await p.waitForTimeout(1200);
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
// linux paste tools
await open('linux');
ok('linux has paste toolbar',(await p.$$('#tool-linux .tbx-tools .tbx-mini')).length===3);
const before=await T('linux-real');
await p.click('#tool-linux .tbx-tools .tbx-mini:text-is("지우기")');await p.waitForTimeout(150);
ok('linux clear -> error level',/ERROR/.test(await T('linux-l')),await T('linux-l'));
await p.evaluate(()=>navigator.clipboard.writeText('              total        used        free      shared  buff/cache   available\nMem:           7900        2000        1000         100        4900        5500\nSwap:          2047           0        2047'));
await p.click('#tool-linux .tbx-tools .tbx-mini:text-is("클립보드에서 붙여넣기")');await p.waitForTimeout(300);
ok('linux paste -> 30.4%',(await T('linux-real'))==='30.4%',await T('linux-real'));
await p.click('#tool-linux .tbx-tools .tbx-mini:text-is("예시로 되돌리기")');await p.waitForTimeout(150);
ok('linux sample restored',(await T('linux-real'))===before,[before,await T('linux-real')]);
await p.screenshot({path:out+'/t_linux.png'});
// aix
await open('aix');ok('aix toolbar',(await p.$$('#tool-aix .tbx-tools .tbx-mini')).length===3);
// xor
await open('xor');
ok('xor formats folded',await p.$eval('#tool-xor details.tbx-adv',d=>!d.open&&d.querySelectorAll('select').length===3));
ok('xor default output present',/^[0-9a-f]+$/.test(await T('xor-o')),await T('xor-o'));
await p.screenshot({path:out+'/t_xor.png'});
// cmd
await open('cmd');
const nopt=await p.$$eval('#tb-cmd-pick option',o=>o.length),ngrp=await p.$$eval('#tb-cmd-pick optgroup',o=>o.length);
ok('cmd select options',nopt>=20&&ngrp===4,[nopt,ngrp]);
ok('cmd old segmented controls hidden',await p.$eval('#tb-cmd-g',e=>e.parentNode.hidden)===true);
const keys=await p.$$eval('#tb-cmd-pick option',o=>o.map(x=>x.value));
await p.selectOption('#tb-cmd-pick','self');await p.waitForTimeout(200);
ok('cmd self-signed',/openssl req -x509/.test(await T('cmd-o')),await T('cmd-o'));
const vis=await p.$$eval('#tool-cmd [data-need]',fs=>fs.filter(f=>!f.hidden).length);
ok('cmd shows only needed fields (<=6)',vis>0&&vis<=6,vis);
await p.selectOption('#tb-cmd-pick','expiry');await p.waitForTimeout(200);
ok('cmd expiry command',/keytool|openssl/.test(await T('cmd-o')),(await T('cmd-o')).slice(0,60));
const vis2=await p.$$eval('#tool-cmd [data-need]',fs=>fs.filter(f=>!f.hidden).length);
console.log('  cmd keys:',keys.join(','),'| visible fields expiry:',vis2);
await p.screenshot({path:out+'/t_cmd.png'});
// original features still work
await open('epoch');await p.click('#tb-epoch-now');await p.waitForTimeout(150);ok('epoch now button still works',/^\d{4}-/.test(await T('epoch-kst')),await T('epoch-kst'));
await open('encode');ok('encode still works',(await T('enc-o')).length>5,await T('enc-o'));
await p.screenshot({path:out+'/t_encode.png'});
console.log(`\n${pass} passed, ${fail} failed | page errors:`,errs);
await b.close()})();
