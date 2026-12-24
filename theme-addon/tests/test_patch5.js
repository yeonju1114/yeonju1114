const fs=require('fs');const {applyAddon}=require('./patch_core.js');
const base=fs.readFileSync('t_base.xml','utf8');
const css5=fs.readFileSync('addon_css.txt','utf8'),js5=fs.readFileSync('addon_script.txt','utf8');
const css41=fs.readFileSync('/home/user/yeonju1114/theme-addon/addon.css.txt','utf8'),js41=fs.readFileSync('/home/user/yeonju1114/theme-addon/addon.script.html','utf8');
const cnt=(s,k)=>s.split(k).length-1;
// A: clean -> v5
const A=applyAddon(base,css5,js5);console.log('A clean->v5 ok',A.ok,'upgraded',A.upgraded);fs.writeFileSync('t_A.xml',A.xml);
// B: simulate user's live theme (v4.1 applied), then v5 upgrade
const old=applyAddon(base,css41,js41);
// v4.1 patcher used its own logic; emulate via old marker insert
const B1=(function(){const sk=']]></b:skin>';let o=base;const i=o.indexOf('var BLOG_CONFIG'),s=o.lastIndexOf('<script',i);o=o.slice(0,s)+js41.trim()+'\n'+o.slice(s);return o.replace(sk,()=>css41.trim()+'\n'+sk)})();
console.log('B1 has 4.1 markers',cnt(B1,'addon v4.1'),cnt(B1,'BGM bar in the top bar'));
const B=applyAddon(B1,css5,js5);console.log('B v4.1->v5 ok',B.ok,'upgraded',B.upgraded,B.msg||'');fs.writeFileSync('t_B.xml',B.xml);
console.log('A==B (upgrade equals clean apply)',A.xml===B.xml);
console.log('B leftovers v4.1:',cnt(B.xml,'addon v4.1'),cnt(B.xml,'BGM bar in the top bar'),'| v5 markers',cnt(B.xml,'addon v5.0'));
console.log('rerun rejected',!applyAddon(B.xml,css5,js5).ok,applyAddon(B.xml,css5,js5).msg);
console.log('bad anchor',applyAddon('<x/>',css5,js5).msg);
console.log('size base/A',base.length,A.xml.length);
