(function () {
  function $(s, r) { return (r || document).querySelector(s); }
  function $$(s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); }
  function fire(el, t) { el.dispatchEvent(new Event(t, { bubbles: true })); }
  function setV(id, v) { var e = document.getElementById('tb-' + id); if (!e) { return; } e.value = String(v); fire(e, 'input'); fire(e, 'change'); }
  function mk(tag, cls, html) { var e = document.createElement(tag); if (cls) { e.className = cls; } if (html) { e.innerHTML = html; } return e; }
  function copyText(text, done) {
    var ok = function () { if (done) { done(true); } };
    var legacy = function () {
      var ta = document.createElement('textarea'); ta.value = text; ta.setAttribute('readonly', ''); ta.style.position = 'fixed'; ta.style.opacity = '0'; document.body.appendChild(ta); ta.select();
      try { document.execCommand('copy'); ok(); } catch (e) { if (done) { done(false); } }
      document.body.removeChild(ta);
    };
    if (navigator.clipboard && window.isSecureContext) { navigator.clipboard.writeText(text).then(ok, legacy); } else { legacy(); }
  }

  /* one-tap sample values for each tool: [label, {inputId: value}] */
  var PRE = {
    bytes: [['512 MB', { 'bytes-v': 512, 'bytes-u': 'MB' }], ['1 GB', { 'bytes-v': 1, 'bytes-u': 'GB' }], ['4 GB', { 'bytes-v': 4, 'bytes-u': 'GB' }], ['16 GB', { 'bytes-v': 16, 'bytes-u': 'GB' }], ['1 TB', { 'bytes-v': 1, 'bytes-u': 'TB' }]],
    usage: [['디스크 120 / 200', { 'usage-a': 120, 'usage-b': 200 }], ['70% 경계', { 'usage-a': 70, 'usage-b': 100 }], ['90% 경계', { 'usage-a': 90, 'usage-b': 100 }]],
    time: [['500 ms', { 'time-v': 500, 'time-u': 'ms' }], ['30 초', { 'time-v': 30, 'time-u': 's' }], ['5 분', { 'time-v': 5, 'time-u': 'm' }], ['1 시간', { 'time-v': 1, 'time-u': 'h' }], ['24 시간', { 'time-v': 24, 'time-u': 'h' }], ['7 일', { 'time-v': 7, 'time-u': 'd' }]],
    jvm: [['RAM 4 GB', { 'jvm-ram': 4096 }], ['RAM 8 GB', { 'jvm-ram': 8192 }], ['RAM 16 GB', { 'jvm-ram': 16384 }], ['RAM 32 GB', { 'jvm-ram': 32768 }], ['힙 50%', { 'jvm-ratio': 50 }], ['힙 70%', { 'jvm-ratio': 70 }]],
    ports: [['tomcat', { 'ports-q': 'tomcat' }], ['weblogic', { 'ports-q': 'weblogic' }], ['websphere', { 'ports-q': 'websphere' }], ['jboss', { 'ports-q': 'jboss' }], ['oracle', { 'ports-q': 'oracle' }], ['ssh', { 'ports-q': 'ssh' }], ['https', { 'ports-q': '443' }]],
    cidr: [['192.168.10.0/24', { 'cidr-v': '192.168.10.0/24' }], ['10.0.0.0/8', { 'cidr-v': '10.0.0.0/8' }], ['172.16.0.0/12', { 'cidr-v': '172.16.0.0/12' }], ['192.168.0.0/16', { 'cidr-v': '192.168.0.0/16' }]],
    chmod: [['600', { 'chmod-n': '600' }], ['640', { 'chmod-n': '640' }], ['644', { 'chmod-n': '644' }], ['700', { 'chmod-n': '700' }], ['750', { 'chmod-n': '750' }], ['755', { 'chmod-n': '755' }], ['777', { 'chmod-n': '777' }]],
    cron: [['5분마다', { 'cron-v': '*/5 * * * *' }], ['매시 정각', { 'cron-v': '0 * * * *' }], ['매일 02:00', { 'cron-v': '0 2 * * *' }], ['평일 09:00', { 'cron-v': '0 9 * * 1-5' }], ['매주 일 03:00', { 'cron-v': '0 3 * * 0' }], ['매월 1일', { 'cron-v': '0 0 1 * *' }]],
    cert: [['날짜 예시', { 'cert-v': '2027-11-13' }], ['notAfter 줄 예시', { 'cert-v': 'notAfter=Nov 13 23:59:59 2027 GMT' }]]
  };

  function addChips(p, id) {
    var list = PRE[id]; if (!list) { return; }
    var anchor = $('.tbx-form', p) || $('.tbx-perm', p); if (!anchor) { return; }
    var row = mk('div', 'tbx-chips'); row.setAttribute('role', 'group'); row.setAttribute('aria-label', '자주 쓰는 값');
    row.appendChild(mk('span', '', '자주 쓰는 값'));
    list.forEach(function (it) {
      var b = mk('button', 'tbx-chip'); b.type = 'button'; b.textContent = it[0];
      b.addEventListener('click', function () { for (var k in it[1]) { setV(k, it[1][k]); } });
      row.appendChild(b);
    });
    anchor.parentNode.insertBefore(row, anchor.nextSibling);
  }

  function addCopyAll(p) {
    var h = null; $$('.tbx-sh', p).forEach(function (x) { if (x.textContent.replace(/\s+/g, '') === '결과') { h = x; } });
    if (!h) { var first = $('.tbx-out', p); if (!first || $('.tbx-acts', p)) { return; } h = mk('div', 'tbx-acts'); first.parentNode.insertBefore(h, first); }
    var b = mk('button', 'tbx-mini'); b.type = 'button'; b.textContent = '결과 전체 복사'; h.className += ' has-act'; h.appendChild(b);
    b.addEventListener('click', function () {
      var lines = [];
      $$('.tbx-out', p).forEach(function (r) {
        var k = $('.k', r), v = $('.v', r); if (!k || !v) { return; }
        var t = (v.textContent || '').trim(); if (!t || t === '-') { return; }
        lines.push(r.className.indexOf('block') >= 0 ? k.textContent.trim() + ':\n' + t : k.textContent.trim() + ': ' + t);
      });
      if (!lines.length) { return; }
      copyText(lines.join('\n'), function (ok) { b.textContent = ok ? '복사됨' : '복사 실패'; setTimeout(function () { b.textContent = '결과 전체 복사'; }, 1400); });
    });
  }

  function focusSelect(p) {
    $$('input.tbx-in', p).forEach(function (i) {
      if (i.type === 'checkbox') { return; }
      i.addEventListener('focus', function () { var t = this; setTimeout(function () { try { t.select(); } catch (e) {} }, 0); });
    });
  }

  function addPasteTools(p, taId, sample) {
    var ta = document.getElementById('tb-' + taId); if (!ta) { return; }
    var wrap = ta.parentNode, bar = mk('div', 'tbx-tools');
    var msg = mk('span', 'tbx-msg'); msg.setAttribute('role', 'status');
    function btn(label, fn) { var b = mk('button', 'tbx-mini'); b.type = 'button'; b.textContent = label; b.addEventListener('click', fn); bar.appendChild(b); }
    btn('클립보드에서 붙여넣기', function () {
      if (navigator.clipboard && navigator.clipboard.readText) {
        navigator.clipboard.readText().then(function (t) { ta.value = t; fire(ta, 'input'); msg.textContent = '붙여넣었습니다'; setTimeout(function () { msg.textContent = ''; }, 1600); },
          function () { msg.textContent = '브라우저가 막았습니다. 입력칸을 누르고 Ctrl+V 를 누르세요'; });
      } else { msg.textContent = '입력칸을 누르고 Ctrl+V 를 누르세요'; }
    });
    btn('지우기', function () { ta.value = ''; fire(ta, 'input'); ta.focus(); });
    if (sample) { var init = ta.defaultValue; btn('예시로 되돌리기', function () { ta.value = init; fire(ta, 'input'); }); }
    bar.appendChild(msg);
    wrap.parentNode.insertBefore(bar, wrap);
    if (sample) { var first = true; ta.addEventListener('focus', function () { if (first) { first = false; var t = this; setTimeout(function () { try { t.select(); } catch (e) {} }, 0); } }); }
  }

  function xorFold(app) {
    var p = $('#tool-xor', app); if (!p) { return; }
    var form = $('.tbx-form', p), ta = document.getElementById('tb-xor-v'); if (!form || !ta) { return; }
    var det = mk('details', 'tbx-adv', '<summary>형식 바꾸기 (기본: text 입력 → hex 출력)</summary><div class="tbx-adv-in"></div>'), inner = $('.tbx-adv-in', det);
    ['xor-kf', 'xor-if', 'xor-of'].forEach(function (id) { var s = document.getElementById('tb-' + id); if (s && s.parentNode) { inner.appendChild(s.parentNode); } });
    form.insertBefore(det, ta.parentNode);
  }

  /* keytool / openssl: one task dropdown instead of group tabs + task buttons */
  function cmdSelect(app) {
    var p = $('#tool-cmd', app), hid = document.getElementById('tb-cmd-t'); if (!p || !hid) { return; }
    var gbtns = $$('#tb-cmd-g button', p); if (!gbtns.length) { return; }
    var cur = hid.value, tasks = [];
    gbtns.forEach(function (g, gi) { g.click(); $$('#tb-cmd-k button', p).forEach(function (b) { tasks.push([gi, g.textContent, b.getAttribute('data-k'), b.textContent]); }); });
    hid.value = cur; fire(hid, 'change');
    if (!tasks.length) { return; }
    var sel = mk('select', 'tbx-sel'); sel.id = 'tb-cmd-pick'; sel.setAttribute('aria-label', '작업 선택');
    var last = -1, og = null;
    tasks.forEach(function (t) {
      if (t[0] !== last) { og = document.createElement('optgroup'); og.label = t[1]; sel.appendChild(og); last = t[0]; }
      var o = document.createElement('option'); o.value = t[2]; o.textContent = t[3]; og.appendChild(o);
    });
    sel.value = cur;
    var wrap = mk('label', 'tbx-f wide', '<span>무엇을 하려고요?</span>'); wrap.appendChild(sel);
    var form = $('.tbx-form', p); form.insertBefore(wrap, form.firstChild);
    ['tb-cmd-g', 'tb-cmd-k'].forEach(function (id) { var x = document.getElementById(id); if (x && x.parentNode) { x.parentNode.hidden = true; } });
    sel.addEventListener('change', function () { hid.value = sel.value; fire(hid, 'change'); });
    hid.addEventListener('change', function () { if (sel.value !== hid.value) { sel.value = hid.value; } });
    var note = $('#tb-cmd-note', p);
    if (note) { note.parentNode.insertBefore(mk('p', 'tbx-note', '작업을 고르면 그 작업에 필요한 입력칸만 나옵니다. 비밀번호는 명령에 넣지 않습니다.'), note); }
  }

  function enhance() {
    var app = $('#toolbox-app'); if (!app || app.getAttribute('data-ux')) { return; }
    var panels = $$('.tbx-panel', app); if (!panels.length) { return; }
    app.setAttribute('data-ux', '1');
    panels.forEach(function (p) {
      var id = p.id.replace('tool-', '');
      try { addChips(p, id); } catch (e1) {}
      try { addCopyAll(p); } catch (e2) {}
      try { focusSelect(p); } catch (e3) {}
    });
    try { xorFold(app); } catch (e5) {}
    try { addPasteTools(null, 'linux-v', true); addPasteTools(null, 'aix-v', true); addPasteTools(null, 'enc-v', false); addPasteTools(null, 'xor-v', false); } catch (e4) {}
    try { cmdSelect(app); } catch (e6) {}
  }
  function run() { try { enhance(); } catch (e) {} }
  if (document.readyState === 'loading') { document.addEventListener('DOMContentLoaded', function () { setTimeout(run, 0); }); } else { setTimeout(run, 0); }
})();
