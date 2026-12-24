import re,subprocess,sys,xml.parsers.expat,json
T='/home/user/theme-work/'
x=open('/home/user/yeonju1114/theme/binary-garden-v4.xml',encoding='utf8').read()
css=open(T+'css_clean.css',encoding='utf8').read(); js=open(T+'main_clean.js',encoding='utf8').read()
x=re.sub(r'(<b:skin>.*?<!\[CDATA\[).*?(\]\]></b:skin>)',lambda m:m.group(1)+css+m.group(2),x,count=1,flags=re.S)
i=x.index('var BLOG_CONFIG'); s=x.rfind('<script',0,i); e=x.index('</script>',i)
base=x[:s]+'<script>\n//<![CDATA[\n'+js+'\n//]]>\n'+x[e:]
open('t_base.xml','w',encoding='utf8').write(base)
def wf(t): xml.parsers.expat.ParserCreate().Parse(t.encode('utf8'),True)
wf(base);print('base wellformed')
