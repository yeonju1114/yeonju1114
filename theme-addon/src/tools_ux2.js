(function () {
  function $(s, r) { return (r || document).querySelector(s); }
  function $$(s, r) { return [].slice.call((r || document).querySelectorAll(s)); }
  var KEY = 'bgtb.v1';
  function load() { try { return JSON.parse(localStorage.getItem(KEY) || '{}') || {}; } catch (e) { return {}; } }
  function save(o) { try { localStorage.setItem(KEY, JSON.stringify(o)); } catch (e) {} }
  function fire(el, t) { var ev; try { ev = new Event(t, { bubbles: true }); } catch (e) { ev = document.createEvent('Event'); ev.initEvent(t, true, true); } el.dispatchEvent(ev); }
  function copyText(t, done) {
    function legacy() { var ta = document.createElement('textarea'); ta.value = t; ta.setAttribute('readonly', ''); ta.style.position = 'fixed'; ta.style.left = '-9999px'; document.body.appendChild(ta); ta.select(); var ok = false; try { ok = document.execCommand('copy'); } catch (e) {} document.body.removeChild(ta); done(ok); }
    if (navigator.clipboard && navigator.clipboard.writeText) { navigator.clipboard.writeText(t).then(function () { done(true); }, legacy); } else { legacy(); }
  }
  /* extra search words (Korean / synonyms) per tool */
  var KW = {
    bytes: '용량 단위 바이트 byte kb mb gb tb', usage: '퍼센트 비율 사용률 증감 percent', time: '시간 초 밀리초 분 타임아웃 timeout',
    epoch: '유닉스 타임스탬프 timestamp 날짜 시각 kst utc', jvm: '힙 heap xmx xms 메모리 자바 java metaspace 스레드',
    linux: '메모리 memory free 리눅스 사용률 swap', aix: '메모리 memory svmon 사용률', ports: '포트 port 방화벽 tomcat was db',
    cidr: '서브넷 subnet ip 네트워크 넷마스크 netmask 대역', chmod: '권한 퍼미션 permission 파일', cron: '크론 crontab 스케줄 배치 주기',
    encode: 'url base64 인코딩 디코딩 utf-8 decode', xor: '암호 복호 암호화 복호화 키', cert: '인증서 만료 ssl tls 만료일 notafter',
    cmd: 'keytool openssl 인증서 명령어 키스토어 keystore jks p12 pkcs12 csr pem'
  };

  function run() {
    var app = document.getElementById('toolbox-app');
    if (!app || app.getAttribute('data-ux2')) { return; }
    var list = $('.tbx-list', app); if (!list) { return; }
    app.setAttribute('data-ux2', '1');
    var st = load(); if (!(st.recent instanceof Array)) { st.recent = []; }
    var items = $$('.tbx-item[data-id]', app), ids = items.map(function (a) { return a.getAttribute('data-id'); });
    st.recent = st.recent.filter(function (x) { return ids.indexOf(x) >= 0; });

    /* ---- 1) find box + recent tools ---- */
    var box = document.createElement('li'); box.className = 'tbx-find';
    box.innerHTML = '<label class="sr-only" for="tbx-q">도구 찾기</label>' +
      '<input id="tbx-q" type="search" placeholder="도구 찾기 (예: 메모리, 포트, 인증서)" autocomplete="off" spellcheck="false" enterkeyhint="go">' +
      '<p class="tbx-none" role="status" hidden>맞는 도구가 없습니다</p><div class="tbx-rec" hidden><span>최근</span></div>';
    list.insertBefore(box, list.firstChild);
    var q = $('#tbx-q', box), none = $('.tbx-none', box), rec = $('.tbx-rec', box);
    var lis = $$('li', list).filter(function (li) { return li !== box; });

    function hay(a) { var id = a.getAttribute('data-id'); return (a.textContent + ' ' + id + ' ' + (KW[id] || '')).toLowerCase(); }
    function filter() {
      var words = q.value.toLowerCase().split(/\s+/).filter(Boolean), shown = 0, i, li, a, ok;
      for (i = 0; lis.length > i; i++) {
        li = lis[i]; a = $('.tbx-item[data-id]', li);
        if (a) { ok = words.every(function (w) { return hay(a).indexOf(w) >= 0; }); li.classList.toggle('tbx-hide', !ok); if (ok) { shown++; } }
        else { li.classList.toggle('tbx-hide', words.length > 0); }
      }
      /* group headers: show again when any tool below them (until the next header) is visible */
      if (words.length) {
        var grp = null, any = false;
        for (i = 0; lis.length > i; i++) {
          li = lis[i];
          if (li.classList.contains('tbx-grp') || li.classList.contains('tbx-sec')) { if (grp) { grp.classList.toggle('tbx-hide', !any); } grp = li.classList.contains('tbx-grp') ? li : null; any = false; continue; }
          if ($('.tbx-item[data-id]', li) && !li.classList.contains('tbx-hide')) { any = true; }
        }
        if (grp) { grp.classList.toggle('tbx-hide', !any); }
      }
      none.hidden = !(words.length && shown === 0);
    }
    function firstVisible() { for (var i = 0; lis.length > i; i++) { var a = $('.tbx-item[data-id]', lis[i]); if (a && !lis[i].classList.contains('tbx-hide')) { return a; } } return null; }
    q.addEventListener('input', filter);
    q.addEventListener('keydown', function (e) {
      if (e.key === 'Enter') { var a = firstVisible(); if (a) { e.preventDefault(); a.click(); } }
      else if (e.key === 'Escape') { q.value = ''; filter(); }
      else if (e.key === 'ArrowDown') { var b = firstVisible(); if (b) { e.preventDefault(); b.focus(); } }
    });

    function renderRecent() {
      $$('a', rec).forEach(function (x) { rec.removeChild(x); });
      st.recent.forEach(function (id) {
        var a = document.createElement('a'); a.href = '#' + id; a.textContent = id;
        a.addEventListener('click', function (e) { var it = $('.tbx-item[data-id="' + id + '"]', app); if (it) { e.preventDefault(); it.click(); } });
        rec.appendChild(a);
      });
      rec.hidden = st.recent.length === 0;
    }
    renderRecent();

    /* ---- 2) remember the current tool (picks may not fire hashchange) ---- */
    var cur = null;
    function onPick() {
      var on = $('.tbx-item.on[data-id]', app); if (!on) { return; }
      var id = on.getAttribute('data-id'); if (id === cur) { return; }
      cur = id; st.last = id; st.recent = [id].concat(st.recent.filter(function (x) { return x !== id; })).slice(0, 4); save(st); renderRecent();
      if (id === 'epoch') { var inp = $('#tool-epoch .tbx-in'), now = document.getElementById('tb-epoch-now'); if (inp && now && !inp.value) { now.click(); } }
    }
    if (window.MutationObserver) { new MutationObserver(onPick).observe(list, { subtree: true, attributes: true, attributeFilter: ['class'] }); }

    /* ---- 3) share link: inputs go into the URL, nothing is sent anywhere ---- */
    function fields(p, id) { return $$('input[id^="tb-' + id + '-"], select[id^="tb-' + id + '-"], textarea[id^="tb-' + id + '-"]', p); }
    function changed(el) {
      if (el.type === 'checkbox' || el.type === 'radio') { return el.checked !== el.defaultChecked; }
      if (el.tagName === 'SELECT') { var d = $$('option', el).filter(function (o) { return o.defaultSelected; })[0] || el.options[0]; return !d || el.value !== d.value; }
      return el.value !== el.defaultValue;
    }
    $$('.tbx-panel', app).forEach(function (p) {
      var id = p.id.replace(/^tool-/, ''), host = $('.tbx-sh.has-act', p) || $('.tbx-acts', p);
      if (!host || $('.tbx-link', p)) { return; }
      var b = document.createElement('button'); b.type = 'button'; b.className = 'tbx-mini tbx-link'; b.textContent = '링크 복사';
      b.title = '지금 입력값이 담긴 주소를 복사합니다 (입력값이 주소에 포함됩니다)';
      var wrap = host.querySelector('.tbx-btns');
      if (!wrap) { wrap = document.createElement('span'); wrap.className = 'tbx-btns'; $$('.tbx-mini', host).forEach(function (m) { wrap.appendChild(m); }); host.appendChild(wrap); }
      wrap.appendChild(b);
      b.addEventListener('click', function () {
        var sp = [];
        fields(p, id).forEach(function (el) {
          if (!changed(el)) { return; }
          var v = (el.type === 'checkbox' || el.type === 'radio') ? (el.checked ? '1' : '0') : el.value;
          if (v.length > 4000) { return; }
          sp.push(encodeURIComponent(el.id.replace(/^tb-/, '')) + '=' + encodeURIComponent(v));
        });
        var url = location.origin + location.pathname + (sp.length ? '?' + sp.join('&') : '') + '#' + id;
        copyText(url, function (ok) { b.textContent = ok ? '링크 복사됨' : '복사 실패'; setTimeout(function () { b.textContent = '링크 복사'; }, 1400); });
      });
    });
    /* apply a shared link: ?cidr-v=10.0.0.0%2F8#cidr */
    var applied = 0;
    try {
      new URLSearchParams(location.search).forEach(function (v, k) {
        if (!/^[a-z0-9]+-[a-z0-9-]+$/.test(k)) { return; }
        var el = document.getElementById('tb-' + k); if (!el || !el.closest('.tbx-panel')) { return; }
        if (el.type === 'checkbox' || el.type === 'radio') { el.checked = v === '1'; fire(el, 'change'); }
        else { el.value = v; fire(el, 'input'); fire(el, 'change'); }
        applied++;
      });
    } catch (e) {}

    /* ---- 4) desktop: reopen the last tool when the page has no #tool ---- */
    var wide = !window.matchMedia || window.matchMedia('(min-width: 901px)').matches;
    if (!location.hash && st.last && wide && !applied) {
      var it = $('.tbx-item[data-id="' + st.last + '"]', app); if (it) { it.click(); }
    }
    onPick();
  }
  function later() { setTimeout(run, 60); }
  if (document.readyState === 'loading') { document.addEventListener('DOMContentLoaded', later); } else { later(); }
})();
