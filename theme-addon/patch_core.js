/* Role: apply Binary Garden addon v5.1 (BGM popover, search overlay, compact hero, simpler tools, toolbox find/recent/share) to a Blogger theme XML.
   Pure function, no I/O. Upgrades a previously applied v4.1 or v5.0 addon in place. */
function applyAddon(xml, css, script) {
  var CSS_MARK = '[addon] Binary Garden addon v5.1';
  var JS_MARK = 'Binary Garden addon v5.1';
  var V50_CSS = '[addon] Binary Garden addon v5.0';
  var V50_JS = '/* Binary Garden addon v5.0:';
  var OLD_CSS = '[addon] BGM bar in the top bar';
  var OLD_JS = 'Binary Garden addon v4.1';
  var skinEnd = ']]></b:skin>', scriptEnd = '<' + '/script>', upgraded = false, s0, a0, b0;
  if (xml.indexOf(CSS_MARK) >= 0 || xml.indexOf(JS_MARK) >= 0) {
    return { ok: false, msg: '이미 v5.1 이 적용된 XML 입니다 (중복 적용 방지). 원본 백업 XML 로 다시 시도하세요.' };
  }
  if (xml.indexOf(V50_JS) >= 0 || xml.indexOf(V50_CSS) >= 0) {
    /* upgrade: drop the v5.0 blocks first */
    s0 = xml.indexOf(V50_JS);
    if (s0 >= 0) {
      a0 = xml.lastIndexOf('<script', s0); b0 = xml.indexOf(scriptEnd, s0);
      if (a0 < 0 || b0 < 0) { return { ok: false, msg: 'v5.0 스크립트 블록 경계를 찾지 못했습니다.' }; }
      b0 += scriptEnd.length; if (xml.charAt(b0) === '\n') { b0 += 1; }
      xml = xml.slice(0, a0) + xml.slice(b0);
    }
    s0 = xml.indexOf(V50_CSS);
    if (s0 >= 0) {
      a0 = xml.lastIndexOf('/*', s0); b0 = xml.indexOf(skinEnd, s0);
      if (a0 < 0 || b0 < 0) { return { ok: false, msg: 'v5.0 CSS 블록 경계를 찾지 못했습니다.' }; }
      xml = xml.slice(0, a0) + xml.slice(b0);
    }
    upgraded = true;
  }
  if (xml.indexOf(OLD_JS) >= 0 || xml.indexOf(OLD_CSS) >= 0) {
    /* upgrade: drop the v4.1 blocks first */
    s0 = xml.indexOf(OLD_JS);
    if (s0 >= 0) {
      a0 = xml.lastIndexOf('<script', s0); b0 = xml.indexOf(scriptEnd, s0);
      if (a0 < 0 || b0 < 0) { return { ok: false, msg: 'v4.1 스크립트 블록 경계를 찾지 못했습니다.' }; }
      b0 += scriptEnd.length; if (xml.charAt(b0) === '\n') { b0 += 1; }
      xml = xml.slice(0, a0) + xml.slice(b0);
    }
    s0 = xml.indexOf(OLD_CSS);
    if (s0 >= 0) {
      a0 = xml.lastIndexOf('/*', s0); b0 = xml.indexOf(skinEnd, s0);
      if (a0 < 0 || b0 < 0) { return { ok: false, msg: 'v4.1 CSS 블록 경계를 찾지 못했습니다.' }; }
      xml = xml.slice(0, a0) + xml.slice(b0);
    }
    upgraded = true;
  }
  var a = xml.split(skinEnd).length - 1;
  if (a !== 1) return { ok: false, msg: 'CSS 삽입 위치(' + skinEnd + ')가 ' + a + '개 입니다. 1개여야 합니다.' };
  var cfg = 'var BLOG_CONFIG';
  var c = xml.split(cfg).length - 1;
  if (c !== 1) return { ok: false, msg: '"' + cfg + '" 가 ' + c + '개 입니다. 1개여야 합니다.' };
  var p = xml.indexOf(cfg);
  var s = xml.lastIndexOf('<script', p);
  if (s < 0 || xml.indexOf(scriptEnd, s) < p) return { ok: false, msg: '메인 <script> 시작 위치를 찾지 못했습니다.' };
  if (css.indexOf(']]>') >= 0 || script.replace(/\/\/\]\]>\s*<\/script>\s*$/, '').indexOf(']]>') >= 0) {
    return { ok: false, msg: '애드온 본문에 ]]> 가 있습니다.' };
  }
  var out = xml.slice(0, s) + script.replace(/^\s+|\s+$/g, '') + '\n' + xml.slice(s);
  out = out.replace(skinEnd, function () { return css.replace(/^\s+|\s+$/g, '') + '\n' + skinEnd; });
  return { ok: true, xml: out, upgraded: upgraded };
}
if (typeof module !== 'undefined') module.exports = { applyAddon: applyAddon };
