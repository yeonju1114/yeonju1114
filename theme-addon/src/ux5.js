(function () {
  function init() {
    var wrap = document.querySelector('.cmd-wrap'), input = document.getElementById('grep-input'), row = document.querySelector('.top-in');
    if (!wrap || !input || !row) { return; }
    var inner = !document.getElementById('post-list'), body = document.body, keep = 0, sb = document.getElementById('bgx-sb');

    function open() {
      if (inner) { body.classList.add('bgx-s'); }
      input.focus(); input.select();
    }
    function close() { body.classList.remove('bgx-s'); }

    if (!sb) {
      sb = document.createElement('button'); sb.type = 'button'; sb.id = 'bgx-sb'; sb.className = 'bgx-sb'; sb.setAttribute('aria-label', '검색 (/)'); sb.title = '검색 ( / )';
      sb.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="6.5" fill="none" stroke="currentColor" stroke-width="2"></circle><path d="M16 16l4.5 4.5" stroke="currentColor" stroke-width="2" stroke-linecap="round"></path></svg>';
      var bgm = document.getElementById('bgm'), acts = row.querySelector('.top-actions');
      if (bgm && bgm.parentNode === row) { row.insertBefore(sb, bgm.nextSibling); } else if (acts) { row.insertBefore(sb, acts); } else { row.appendChild(sb); }
      sb.addEventListener('click', function (e) { e.stopPropagation(); open(); });
    }

    if (!inner) { return; }
    body.classList.add('bgx-inner');
    input.placeholder = '검색 (예: JVM, 403)';
    /* any way of focusing the box (Search button, "/", Ctrl+K, tapping the icon) opens the overlay */
    input.addEventListener('focus', function () { body.classList.add('bgx-s'); });
    wrap.addEventListener('mousedown', function () { keep = Date.now(); });
    wrap.addEventListener('touchstart', function () { keep = Date.now(); }, { passive: true });
    wrap.addEventListener('focusout', function () {
      setTimeout(function () { if (Date.now() - keep < 400) { return; } if (!wrap.contains(document.activeElement)) { close(); } }, 120);
    });
    document.addEventListener('click', function (e) {
      if (!body.classList.contains('bgx-s')) { return; }
      if (e.target.closest && (e.target.closest('.cmd-wrap') || e.target.closest('#bg-search') || e.target.closest('#bgx-sb'))) { return; }
      close();
    });
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape') { close(); } });
  }
  if (document.readyState === 'loading') { document.addEventListener('DOMContentLoaded', function () { setTimeout(init, 0); }); } else { setTimeout(init, 0); }
})();
