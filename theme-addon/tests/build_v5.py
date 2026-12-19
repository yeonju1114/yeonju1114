import re
d='/home/user/theme-work/v5/'
def rd(n): return open(d+n,encoding='utf8').read().strip('\n')
css=open(d+'addon.css',encoding='utf8').read()
parts=[('bgfm-engine','bgfm_engine.js'),('bgfm-bar','bgfm_bar.js'),('tools-ux','tools_ux.js'),('tools-ux2','tools_ux2.js'),('ux5','ux5.js')]
body=''
for n,f in parts:
    body+="try {\n/* --- %s --- */\n%s\n} catch (e) { if (window.console) { console.warn('addon %s', e); } }\n"%(n,rd(f),n)
script="<script>\n//<![CDATA[\n/* Binary Garden addon v5.1: BGM icon+popover, search overlay, compact hero, simpler tools, toolbox find/recent/share. Self-contained; safe to remove as one block. */\n"+body+"//]]>\n</script>"
assert ']]>' not in body and ']]>' not in css
open(d+'addon_css.txt','w',encoding='utf8').write(css)
open(d+'addon_script.txt','w',encoding='utf8').write(script)
# test pages from clean live snapshots
for n in ['home','post','tools','game','about','search']:
    t=open(f'/home/user/theme-work/live3/{n}_clean.html',encoding='utf8').read()
    i=t.index('</style>'); j=t.index('var BLOG_CONFIG'); s=t.rfind('<script',0,j)
    # style: insert before the LAST </style> that belongs to theme skin: use first </style> after '.bg-cats'
    k=t.rfind('</style>',0,t.index('<body'))
    t=t[:k]+css+t[k:]
    s=t.rfind('<script',0,t.index('var BLOG_CONFIG'))
    t=t[:s]+script+'\n'+t[s:]
    open(f'/home/user/theme-work/v5/test_{n}.html','w',encoding='utf8').write(t)
print('built',len(css),len(script))
