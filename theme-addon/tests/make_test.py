import sys, os
css = open('/home/user/theme-work/addon_css.txt', encoding='utf-8').read()
script = open('/home/user/theme-work/addon_script.txt', encoding='utf-8').read()
os.makedirs('/home/user/theme-work/test', exist_ok=True)

def patch(src, dst):
    live = open(src, encoding='utf-8').read()
    i = live.find('--amber')
    e = live.find('</style>', i)
    live = live[:e] + css + live[e:]
    j = live.find('var BLOG_CONFIG')
    sc = live.rfind('<script', 0, j)
    live = live[:sc] + script + live[sc:]
    open(dst, 'w', encoding='utf-8').write(live)
    print(dst, len(live))

patch('/home/user/theme-work/live/home.html', '/home/user/theme-work/test/home_p.html')
patch('/home/user/theme-work/live/tools.html', '/home/user/theme-work/test/tools_p.html')
patch('/home/user/theme-work/live/game.html', '/home/user/theme-work/test/game_p.html')
