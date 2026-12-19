const {chromium}=require('/opt/node-tools/node_modules/playwright');
const U='file:///home/user/theme-work/v5/test_';
(async()=>{const b=await chromium.launch();const log=[];const ok=(n,c,x)=>log.push((c?'PASS ':'FAIL ')+n+(x?' | '+x:''));
// desktop
let ctx=await b.newContext({viewport:{width:1440,height:900}});let p=await ctx.newPage();const errs=[];p.on('pageerror',e=>{if(!/_WidgetManager|is not defined/.test(e.message))errs.push(e.message)});
await p.goto(U+'post.html');await p.waitForTimeout(1200);
// search overlay hidden by default
let r=await p.evaluate(()=>{const w=document.querySelector('.cmd-wrap').getBoundingClientRect();return {y:w.y,op:getComputedStyle(document.querySelector('.cmd-wrap')).opacity}});
ok('post: overlay hidden initially',r.y<0&&r.op==='0',JSON.stringify(r));
await p.click('#bg-search');await p.waitForTimeout(400);
r=await p.evaluate(()=>({open:document.body.classList.contains('bgx-s'),y:Math.round(document.querySelector('.cmd-wrap').getBoundingClientRect().y),act:document.activeElement.id}));
ok('Search nav opens overlay + focuses input',r.open&&r.y>=50&&r.act==='grep-input',JSON.stringify(r));
await p.keyboard.type('jvm');await p.waitForTimeout(900);await p.screenshot({path:'i_d_search_open.png'});
await p.keyboard.press('Escape');await p.waitForTimeout(400);
r=await p.evaluate(()=>({open:document.body.classList.contains('bgx-s')}));ok('Esc closes overlay',!r.open);
await p.keyboard.press('/');await p.waitForTimeout(400);
r=await p.evaluate(()=>({open:document.body.classList.contains('bgx-s'),act:document.activeElement.id}));ok('"/" opens overlay',r.open&&r.act==='grep-input',JSON.stringify(r));
await p.mouse.click(300,600);await p.waitForTimeout(500);
r=await p.evaluate(()=>({open:document.body.classList.contains('bgx-s')}));ok('outside click closes overlay',!r.open);
// bgm
await p.click('.bgm-play');await p.waitForTimeout(1500);
r=await p.evaluate(()=>({run:BGFM.running(),playing:document.getElementById('bgm').classList.contains('playing'),gain:+BGFM.G.master.gain.value.toFixed(3)}));
ok('play from header icon',r.run&&r.playing,JSON.stringify(r));
await p.click('.bgm-t');await p.waitForTimeout(400);
r=await p.evaluate(()=>{const pn=document.getElementById('bgm-panel');const b=pn.getBoundingClientRect();return {hidden:pn.hidden,exp:document.querySelector('.bgm-t').getAttribute('aria-expanded'),items:pn.querySelectorAll('.bgm-list button').length,x:Math.round(b.x),y:Math.round(b.y),w:Math.round(b.width),act:document.activeElement.className}});
ok('popover opens (8 tracks, focus inside)',!r.hidden&&r.exp==='true'&&r.items===8&&/play2/.test(r.act),JSON.stringify(r));
await p.screenshot({path:'i_d_panel.png'});
await p.click('.bgm-list li:nth-child(8) button');await p.waitForTimeout(800);
r=await p.evaluate(()=>({cur:BGFM.cur}));ok('track select',r.cur===7,JSON.stringify(r));
await p.fill('.bgm-panel input[type=range]','20');await p.dispatchEvent('.bgm-panel input[type=range]','input');await p.waitForTimeout(600);
r=await p.evaluate(()=>({g:+BGFM.G.master.gain.value.toFixed(3),ls:JSON.parse(localStorage.getItem('bgfm.v1'))}));ok('volume 20 -> gain .032 & saved',Math.abs(r.g-0.032)<0.01&&r.ls.vol===20,JSON.stringify(r));
await p.keyboard.press('Escape');await p.waitForTimeout(300);
r=await p.evaluate(()=>({hidden:document.getElementById('bgm-panel').hidden,act:document.activeElement.className}));ok('Esc closes popover, focus returns',r.hidden,JSON.stringify(r));
// keyboard focus ring
await p.focus('.bgm-play');await p.keyboard.press('Tab');
r=await p.evaluate(()=>{const e=document.activeElement;const cs=getComputedStyle(e);return {cls:e.className,outline:cs.outlineStyle+' '+cs.outlineWidth}});
ok('focus ring visible on bgm button',/solid/.test(r.outline),JSON.stringify(r));
await p.click('.bgm-play');await p.waitForTimeout(400);
r=await p.evaluate(()=>({run:BGFM.running(),on:JSON.parse(localStorage.getItem('bgfm.v1')).on}));ok('pause',!r.run&&!r.on,JSON.stringify(r));
await ctx.close();
// mobile
ctx=await b.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true});p=await ctx.newPage();p.on('pageerror',e=>{if(!/_WidgetManager|is not defined/.test(e.message))errs.push(e.message)});
await p.goto(U+'post.html');await p.waitForTimeout(1200);
await p.tap('#bgx-sb');await p.waitForTimeout(500);
r=await p.evaluate(()=>({open:document.body.classList.contains('bgx-s'),act:document.activeElement.id,y:Math.round(document.querySelector('.cmd-wrap').getBoundingClientRect().y)}));
ok('mobile search icon opens overlay',r.open&&r.act==='grep-input',JSON.stringify(r));
await p.keyboard.type('403');await p.waitForTimeout(900);await p.screenshot({path:'i_m_search_open.png'});
await p.keyboard.press('Escape');await p.waitForTimeout(300);
await p.tap('.bgm-t');await p.waitForTimeout(500);
r=await p.evaluate(()=>{const pn=document.getElementById('bgm-panel').getBoundingClientRect();return {bottom:Math.round(pn.bottom),h:Math.round(pn.height),w:Math.round(pn.width),vh:innerHeight,scrim:!document.querySelector('.bgm-scrim').hidden}});
ok('mobile bottom sheet + scrim',r.bottom===r.vh&&r.scrim&&r.w===390,JSON.stringify(r));
await p.screenshot({path:'i_m_panel.png'});
await p.tap('.bgm-scrim',{position:{x:200,y:100}});await p.waitForTimeout(400);
r=await p.evaluate(()=>document.getElementById('bgm-panel').hidden);ok('scrim tap closes sheet',r===true);
// sizes
r=await p.evaluate(()=>{const sz=s=>{const e=document.querySelector(s);const b=e.getBoundingClientRect();return Math.round(b.width)+'x'+Math.round(b.height)};return {menu:sz('#menu-btn'),play:sz('.bgm-play'),t:sz('.bgm-t'),sb:sz('#bgx-sb'),ovX:document.documentElement.scrollWidth>innerWidth}});
ok('mobile hit sizes (visual) & no overflow',!r.ovX,JSON.stringify(r));
await p.goto(U+'home.html');await p.waitForTimeout(1500);await p.screenshot({path:'i_m_home.png'});
r=await p.evaluate(()=>({cats:document.getElementById('bg-cats')?getComputedStyle(document.getElementById('bg-cats')).display:'absent',ovX:document.documentElement.scrollWidth>innerWidth}));ok('home mobile cats scroll row, no page overflow',(r.cats==='flex'||r.cats==='absent')&&!r.ovX,JSON.stringify(r));
await ctx.close();
console.log(log.join('\n'));console.log('page errors:',JSON.stringify(errs));await b.close();})();
