import json,sys
d=sys.argv[1]
core=open(d+'/patch_core.js',encoding='utf8').read()
css=open(d+'/addon.css.txt',encoding='utf8').read()
js=open(d+'/addon.script.html',encoding='utf8').read()
def lit(s): return json.dumps(s).replace('</','<\\/').replace('<!--','<\\!--')
html='''<!DOCTYPE html><html lang="ko"><meta charset="utf-8"><title>Binary Garden 애드온 패처</title>
<style>body{font:15px/1.6 sans-serif;max-width:640px;margin:40px auto;padding:0 16px;background:#0c1512;color:#d8efe0}
#drop{border:2px dashed #7ddc9f;border-radius:8px;padding:40px;text-align:center;cursor:pointer}a,button{color:#7ddc9f}#msg{margin-top:16px;white-space:pre-wrap}</style>
<h1>Binary Garden 애드온 패처</h1>
<p>Blogger 에서 받은 <b>현재 테마 백업 XML</b>을 아래에 놓으면 애드온 v5.1(BGM·검색·툴박스 개선)이 추가된 XML 을 내려받습니다. 파일은 브라우저 밖으로 나가지 않습니다.</p>
<label id="drop"><input id="f" type="file" accept=".xml" hidden>XML 파일을 끌어다 놓거나 클릭</label><div id="msg"></div>
<script>
'''+core+'''
var CSS='''+lit(css)+''',JS='''+lit(js)+''';
var drop=document.getElementById('drop'),msg=document.getElementById('msg');
function handle(file){var r=new FileReader();r.onload=function(){
 var res=applyAddon(String(r.result),CSS,JS);
 if(!res.ok){msg.textContent='실패: '+res.msg;return;}
 var a=document.createElement('a');a.href=URL.createObjectURL(new Blob([res.xml],{type:'text/xml'}));
 a.download=file.name.replace(/\\.xml$/i,'')+'-addon.xml';a.textContent='패치된 XML 다운로드 ('+a.download+')';
 msg.textContent='성공. ';msg.appendChild(a);};r.readAsText(file);}
document.getElementById('f').onchange=function(e){if(e.target.files[0])handle(e.target.files[0]);};
drop.ondragover=function(e){e.preventDefault();};
drop.ondrop=function(e){e.preventDefault();if(e.dataTransfer.files[0])handle(e.dataTransfer.files[0]);};
</script></html>'''
open(d+'/patcher.html','w',encoding='utf8').write(html)
