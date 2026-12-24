const {chromium}=require('/opt/node-tools/node_modules/playwright');
(async()=>{const b=await chromium.launch();const out=[];
for(const [vn,w,h,mob] of [['desktop',1440,900,false],['mobile',390,844,true]]){
 for(const n of ['home','post','tools']){
  for(const [lab,f] of [['before','/home/user/theme-work/live2/'+n+'_clean.html'],['after','/home/user/theme-work/v5/test_'+n+'.html']]){
   const ctx=await b.newContext({viewport:{width:w,height:h},hasTouch:mob,isMobile:mob});const p=await ctx.newPage();
   await p.goto('file://'+f);await p.waitForTimeout(1500);
   const m=await p.evaluate(()=>{const vis=e=>{const r=e.getBoundingClientRect();const cs=getComputedStyle(e);return r.width>0&&r.height>0&&cs.visibility!=='hidden'&&cs.display!=='none'&&cs.opacity!=='0'};
    const ctl=[...document.querySelectorAll('header a,header button,nav a,nav button,.site-footer a,.bgm button,.bgx-sb,.cmd input')].filter(vis);
    const small=ctl.filter(e=>{let r=e.getBoundingClientRect(),h=r.height,w=r.width;const a=getComputedStyle(e,'::after');if(a.content&&a.content!=='none'&&a.position==='absolute'){h+=8;w+=8}return h<44||w<44});
    const fs=[...document.querySelectorAll('body *')].filter(e=>e.children.length===0&&(e.textContent||'').trim()&&vis(e)&&!/^(SCRIPT|STYLE|svg|path)$/i.test(e.tagName)).filter(e=>parseFloat(getComputedStyle(e).fontSize)<12).length;
    const rows=[...document.querySelectorAll('#post-list .row,.bg-recent a,.row')].filter(vis);const first=rows[0]&&Math.round(rows[0].getBoundingClientRect().y);
    return {smallCtl:small.length,ctl:ctl.length,fontUnder12:fs,firstPostY:first,hero:(()=>{const e=document.querySelector('.bg-home .bg-shell');return e&&Math.round(e.getBoundingClientRect().height)})()}});
   out.push(`${vn} ${n} ${lab}: ${JSON.stringify(m)}`);await ctx.close();}}}
console.log(out.join('\n'));await b.close();})();
