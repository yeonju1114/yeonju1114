const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch(); // default autoplay policy
const c=await b.newContext({viewport:{width:1440,height:900}});
const p=await c.newPage();const errs=[];p.on('pageerror',e=>{if(!/_WidgetManager/.test(e.message))errs.push(e.message)});
await p.route('**/*',r=>{r.request().url().startsWith('file:')?r.continue():r.abort()});
await p.goto('file:///home/user/theme-work/test/tools_p.html');
await p.evaluate(()=>localStorage.setItem('bgfm.v1',JSON.stringify({i:2,vol:50,on:true,auto:true,pos:0.2})));
await p.reload();await p.waitForTimeout(1000);
console.log('no-gesture page load: state=',await p.evaluate(()=>BGFM.ctx&&BGFM.ctx.state),'| label=',await p.textContent('.bgm-name'),'| waiting class=',await p.$eval('#bgm',e=>e.classList.contains('waiting')));
await p.mouse.click(700,500);await p.waitForTimeout(1500);
console.log('after one click: state=',await p.evaluate(()=>BGFM.ctx.state),'| label=',await p.textContent('.bgm-name'),'| playing class=',await p.$eval('#bgm',e=>e.classList.contains('playing')));
// mobile
const m=await b.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true});
const mp=await m.newPage();await mp.route('**/*',r=>{r.request().url().startsWith('file:')?r.continue():r.abort()});
await mp.goto('file:///home/user/theme-work/test/home_p.html');await mp.waitForTimeout(800);
console.log('mobile overflow',await mp.evaluate(()=>document.documentElement.scrollWidth-document.documentElement.clientWidth));
await mp.screenshot({path:'/home/user/theme-work/test/p_mobile.png',clip:{x:0,y:0,width:390,height:80}});
await mp.tap('.bgm-t');await mp.waitForTimeout(300);
await mp.screenshot({path:'/home/user/theme-work/test/p_mobile_panel.png'});
console.log('errors',errs);await b.close()})();
