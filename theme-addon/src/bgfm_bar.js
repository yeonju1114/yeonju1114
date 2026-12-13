(function () {
  var B = window.BGFM;
  if (!B) { return; }
  var KEY = 'bgfm.v1', st = { i: 2, vol: 50, on: false, auto: true, pos: 0 }, k0;
  try { var s0 = JSON.parse(localStorage.getItem(KEY) || '{}'); for (k0 in s0) { st[k0] = s0[k0]; } } catch (e0) {}
  if (!(st.i >= 0 && B.count > st.i)) { st.i = 2; }
  if (!(st.vol >= 0 && 100 >= st.vol)) { st.vol = 50; }
  function save() { try { localStorage.setItem(KEY, JSON.stringify(st)); } catch (e1) {} }
  /* gentle by default: slider 50 is about -14 dB of the mastered level, 100 is about -2 dB */
  function gainOf(v) { return 0.8 * (v / 100) * (v / 100); }
  B.auto = st.auto !== false; B.setVol(gainOf(st.vol));

  var ICON = {
    play: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M8 5v14l11-7z"></path></svg>',
    pause: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 5h4v14H6zM14 5h4v14h-4z"></path></svg>',
    prev: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6h2v12H6zM20 6v12L9 12z"></path></svg>',
    next: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M16 6h2v12h-2zM4 6v12l11-6z"></path></svg>',
    chev: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 9l6 6 6-6" fill="none" stroke="currentColor" stroke-width="2.4"></path></svg>'
  };
  var host, panel, scrim, btnPanel, nameEl, volTxt, posEl, listBtns = [], armed = false, panelOpen = false, lastFocus = null;

  function all(sel) {
    var a = host.querySelectorAll(sel), b = panel.querySelectorAll(sel), r = [], j;
    for (j = 0; a.length > j; j++) { r.push(a[j]); }
    for (j = 0; b.length > j; j++) { r.push(b[j]); }
    return r;
  }

  function build() {
    var row = document.querySelector('.top-in');
    if (!row || document.getElementById('bgm')) { return false; }
    host = document.createElement('div'); host.className = 'bgm'; host.id = 'bgm';
    host.innerHTML =
      '<button type="button" class="bgm-b bgm-play" data-a="toggle" aria-label="BGM 재생/일시정지"></button>' +
      '<button type="button" class="bgm-b bgm-t" data-a="panel" aria-expanded="false" aria-controls="bgm-panel" aria-label="BGM 목록 열기"><span class="bgm-eq" aria-hidden="true"><i></i><i></i><i></i></span><span class="bgm-chev"></span></button>' +
      '<span class="bgm-hint" aria-hidden="true">클릭하면 이어 듣기</span>';
    panel = document.createElement('div'); panel.className = 'bgm-panel'; panel.id = 'bgm-panel'; panel.hidden = true;
    panel.setAttribute('role', 'dialog'); panel.setAttribute('aria-label', 'BGM 플레이어');
    panel.innerHTML =
      '<div class="bgm-ph"><b>♪ BINARY GARDEN FM</b><button type="button" class="bgm-x" data-a="close" aria-label="닫기">×</button></div>' +
      '<div class="bgm-now"><b data-r="pname"></b><span data-r="psub"></span></div>' +
      '<div class="bgm-bar"><i data-r="pos"></i></div>' +
      '<div class="bgm-ctl"><button type="button" class="bgm-b" data-a="prev" aria-label="이전 곡"></button><button type="button" class="bgm-b bgm-play2" data-a="toggle" aria-label="재생/일시정지"></button><button type="button" class="bgm-b" data-a="next" aria-label="다음 곡"></button>' +
      '<label class="bgm-pv">음량 <input type="range" min="0" max="100" step="1" data-a="vol" aria-label="BGM 음량"><em data-r="vt"></em></label></div>' +
      '<ol class="bgm-list"></ol>' +
      '<label class="bgm-auto"><input type="checkbox" data-a="auto"> 한 곡이 끝나면 다음 곡으로</label>' +
      '<p class="bgm-note">잔잔한 음량으로 시작합니다. 페이지를 옮기면 소리가 잠시 멈추고, 아무 곳이나 한 번 누르면 이어서 재생됩니다.</p>';
    scrim = document.createElement('div'); scrim.className = 'bgm-scrim'; scrim.hidden = true;
    var nav = document.getElementById('nav');
    if (nav && nav.parentNode === row) { row.insertBefore(host, nav); } else { var acts = row.querySelector('.top-actions'); if (acts) { row.insertBefore(host, acts); } else { row.appendChild(host); } }
    document.body.appendChild(scrim); document.body.appendChild(panel);
    btnPanel = host.querySelector('.bgm-t'); host.querySelector('.bgm-chev').innerHTML = ICON.chev;
    posEl = panel.querySelector('[data-r="pos"]'); volTxt = panel.querySelector('[data-r="vt"]');
    var j, ps = panel.querySelectorAll('[data-a="prev"]'), ns = panel.querySelectorAll('[data-a="next"]');
    for (j = 0; ps.length > j; j++) { ps[j].innerHTML = ICON.prev; }
    for (j = 0; ns.length > j; j++) { ns[j].innerHTML = ICON.next; }
    panel.querySelector('[data-a="vol"]').value = String(st.vol);
    panel.querySelector('[data-a="auto"]').checked = B.auto;
    var ol = panel.querySelector('.bgm-list'), i;
    for (i = 0; B.count > i; i++) {
      (function (k) {
        var li = document.createElement('li'), b = document.createElement('button'); b.type = 'button'; b.setAttribute('data-k', String(k));
        b.innerHTML = '<span class="bgm-n">0' + (k + 1) + '</span><span class="bgm-tt"><b></b><span></span></span><span class="bgm-st"></span>';
        b.querySelector('b').textContent = B.info[k].name; b.querySelector('.bgm-tt span').textContent = B.info[k].sub; b.querySelector('.bgm-st').textContent = B.info[k].style;
        li.appendChild(b); ol.appendChild(li); listBtns.push(b);
      })(i);
    }
    return true;
  }

  function running() { return B.running(); }
  function refresh() {
    if (!host) { return; }
    var run = running(), waiting = !!(B.ctx && !run && st.on && B.playing), idx = B.cur >= 0 ? B.cur : st.i, j, txt = B.info[idx].name;
    host.classList.toggle('playing', run); host.classList.toggle('waiting', waiting);
    var pl = all('[data-a="toggle"]'); for (j = 0; pl.length > j; j++) { pl[j].innerHTML = run ? ICON.pause : ICON.play; }
    var lab = waiting ? 'BGM 이어 듣기 (클릭)' : (run ? 'BGM 일시정지 — ' + txt : 'BGM 재생 — ' + txt);
    host.querySelector('.bgm-play').setAttribute('aria-label', lab); host.querySelector('.bgm-play').title = lab;
    btnPanel.title = 'BGM 목록 · ' + txt;
    panel.querySelector('[data-r="pname"]').textContent = txt;
    panel.querySelector('[data-r="psub"]').textContent = B.info[idx].sub + ' · ' + B.info[idx].style;
    for (j = 0; listBtns.length > j; j++) { listBtns[j].className = (j === idx && B.cur >= 0) ? 'on' : ''; }
    volTxt.textContent = st.vol + '%';
    if (B.cur >= 0) { if (B.cur !== st.i) { st.i = B.cur; save(); } }
  }

  function startPlay(i, frac) {
    st.i = i; st.on = true; save();
    B.play(i, frac || 0);
    setTimeout(function () { if (B.ctx && !running()) { arm(); } refresh(); }, 150);
    refresh();
  }
  function arm() {
    if (armed) { return; }
    armed = true;
    var go = function () {
      if (!armed) { return; }
      armed = false;
      ['pointerdown', 'keydown', 'touchstart'].forEach(function (t) { document.removeEventListener(t, go, true); });
      B.resume(); setTimeout(refresh, 200);
    };
    ['pointerdown', 'keydown', 'touchstart'].forEach(function (t) { document.addEventListener(t, go, true); });
  }
  function place() {
    var r = host.getBoundingClientRect(), w = Math.min(380, window.innerWidth - 16), left = Math.max(8, Math.min(r.left, window.innerWidth - w - 8));
    var hb = document.querySelector('.top'), top = hb ? hb.getBoundingClientRect().bottom + 6 : 62;
    panel.style.left = left + 'px'; panel.style.top = top + 'px'; panel.style.width = w + 'px';
  }
  function openPanel(open) {
    if (open === panelOpen) { if (open) { place(); } return; }
    panelOpen = open; panel.hidden = !open; scrim.hidden = !open; btnPanel.setAttribute('aria-expanded', open ? 'true' : 'false');
    if (open) {
      lastFocus = document.activeElement; place();
      var f = panel.querySelector('.bgm-play2'); if (f) { f.focus(); }
    } else if (lastFocus && lastFocus.focus) { lastFocus.focus(); lastFocus = null; }
  }

  function onClick(ev) {
    var t = ev.target.closest ? ev.target.closest('[data-a], [data-k]') : null; if (!t) { return; }
    var a = t.getAttribute('data-a'), k = t.getAttribute('data-k');
    if (k !== null) { startPlay(parseInt(k, 10), 0); return; }
    if (a === 'toggle') {
      if (!B.ctx) { startPlay(st.i, 0); }
      else if (running()) { B.toggle(); st.on = false; save(); }
      else { B.resume(); st.on = true; save(); }
      setTimeout(refresh, 120);
    } else if (a === 'next') { st.on = true; B.next(); save(); }
    else if (a === 'prev') { st.on = true; B.prev(); save(); }
    else if (a === 'panel') { openPanel(!panelOpen); }
    else if (a === 'close') { openPanel(false); }
  }
  function onInput(ev) {
    var t = ev.target; if (t.getAttribute('data-a') !== 'vol') { return; }
    st.vol = parseInt(t.value, 10) || 0; B.setVol(gainOf(st.vol)); save();
    volTxt.textContent = st.vol + '%';
  }
  function onChange(ev) { if (ev.target.getAttribute('data-a') === 'auto') { B.auto = ev.target.checked; st.auto = B.auto; save(); } }

  function init() {
    if (!build()) { return; }
    refresh();
    host.addEventListener('click', onClick); panel.addEventListener('click', onClick);
    panel.addEventListener('input', onInput); panel.addEventListener('change', onChange);
    scrim.addEventListener('click', function () { openPanel(false); });
    document.addEventListener('click', function (ev) { if (panelOpen) { if (!host.contains(ev.target) && !panel.contains(ev.target)) { openPanel(false); } } });
    document.addEventListener('keydown', function (ev) { if (ev.key === 'Escape') { if (panelOpen) { openPanel(false); } } });
    window.addEventListener('resize', function () { if (panelOpen) { place(); } });
    B.onchange = refresh;
    setInterval(function () {
      if (running()) { st.pos = B.pos(); save(); if (panelOpen) { posEl.style.width = Math.round(B.pos() * 100) + '%'; } }
    }, 1500);
    window.addEventListener('pagehide', function () { if (running()) { st.pos = B.pos(); save(); } });
    if (st.on) { startPlay(st.i, st.pos || 0); }
  }
  if (document.readyState === 'loading') { document.addEventListener('DOMContentLoaded', function () { setTimeout(init, 0); }); } else { setTimeout(init, 0); }
})();
