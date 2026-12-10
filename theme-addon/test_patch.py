import re,subprocess,sys,xml.parsers.expat
x=open('/home/user/yeonju1114/theme/binary-garden-v4.xml',encoding='utf8').read()
css=open('live_theme.css',encoding='utf8').read(); js=open('live_main.js',encoding='utf8').read()
x=re.sub(r'(<b:skin>.*?<!\[CDATA\[).*?(\]\]></b:skin>)',lambda m:m.group(1)+css+m.group(2),x,count=1,flags=re.S)
i=x.index('var BLOG_CONFIG'); s=x.rfind('<script',0,i); e=x.index('</script>',i)
x=x[:s]+'<script>\n'+js+'\n'+x[e:]
open('pkg/test_in.xml','w',encoding='utf8').write(x)
def wf(t):
  p=xml.parsers.expat.ParserCreate(); p.Parse(t.encode('utf8'),True)
wf(x); print('input wellformed')
