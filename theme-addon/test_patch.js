const fs=require('fs');const {applyAddon}=require('./patch_core.js');
const x=fs.readFileSync(__dirname+'/test_in.xml','utf8');
const css=fs.readFileSync(__dirname+'/addon.css.txt','utf8'),js=fs.readFileSync(__dirname+'/addon.script.html','utf8');
const r=applyAddon(x,css,js);console.log('ok',r.ok,r.msg||'');
fs.writeFileSync(__dirname+'/test_out.xml',r.xml);
const r2=applyAddon(r.xml,css,js);console.log('rerun rejected',!r2.ok,r2.msg);
console.log('bad anchor',applyAddon('<x/>',css,js).msg);
