/* Role: apply Binary Garden addon (BGM bar + simpler tools) to a Blogger theme XML. Pure function, no I/O. */
function applyAddon(xml, css, script) {
  var CSS_MARK = '[addon] BGM bar in the top bar';
  var JS_MARK = 'Binary Garden addon v4.1';
  if (xml.indexOf(CSS_MARK) >= 0 || xml.indexOf(JS_MARK) >= 0) {
    return { ok: false, msg: '이미 패치된 XML 입니다 (중복 적용 방지). 원본 백업 XML 로 다시 시도하세요.' };
  }
  var skinEnd = ']]></b:skin>';
  var a = xml.split(skinEnd).length - 1;
  if (a !== 1) return { ok: false, msg: 'CSS 삽입 위치(' + skinEnd + ')가 ' + a + '개 입니다. 1개여야 합니다.' };
  var cfg = 'var BLOG_CONFIG';
  var c = xml.split(cfg).length - 1;
  if (c !== 1) return { ok: false, msg: '"' + cfg + '" 가 ' + c + '개 입니다. 1개여야 합니다.' };
  var p = xml.indexOf(cfg);
  var s = xml.lastIndexOf('<script', p);
  if (s < 0 || xml.indexOf('<' + '/script>', s) < p) return { ok: false, msg: '메인 <script> 시작 위치를 찾지 못했습니다.' };
  if (css.indexOf(']]>') >= 0 || script.replace(/\/\/\]\]>\s*<\/script>\s*$/, '').indexOf(']]>') >= 0) {
    return { ok: false, msg: '애드온 본문에 ]]> 가 있습니다.' };
  }
  var out = xml.slice(0, s) + script.replace(/^\s+|\s+$/g, '') + '\n' + xml.slice(s);
  out = out.replace(skinEnd, css.replace(/^\s+|\s+$/g, '') + '\n' + skinEnd);
  return { ok: true, xml: out };
}
if (typeof module !== 'undefined') module.exports = { applyAddon: applyAddon };
