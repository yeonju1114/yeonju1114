/* Binary Garden BGM engine: 5 original tracks synthesized with Web Audio (no audio files). */
(function (root) {
  var NOTES = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
  function nn(s) {
    var acc = s.charAt(1), off = 0, oct;
    if (acc === '#') { off = 1; oct = parseInt(s.substr(2), 10); }
    else if (acc === 'b') { off = -1; oct = parseInt(s.substr(2), 10); }
    else { oct = parseInt(s.substr(1), 10); }
    return (oct + 1) * 12 + NOTES[s.charAt(0)] + off;
  }
  function mtof(m) { return 440 * Math.pow(2, (m - 69) / 12); }

  /* ---------- event building ---------- */
  function Builder(swing) {
    var ev = [];
    this.ev = ev; this.swing = swing || 0;
    this.add = function (t, i, m, d, v, x) { ev.push({ t: t, i: i, m: m, d: d, v: v === undefined ? 0.8 : v, x: x }); };
  }
  function stepBeat(b, bar, st) { return bar * 4 + st * 0.25 + ((st % 2 === 1) ? b.swing * 0.25 : 0); }
  function steps(b, bar, list, inst, m, d, v) {
    for (var i = 0; list.length > i; i++) {
      var vv = v;
      if (typeof v === 'object') { vv = v[i % v.length]; }
      b.add(stepBeat(b, bar, list[i]), inst, m, d, vv);
    }
  }
  function mel(b, startBar, str, inst, trans, vel, lenMul) {
    var toks = str.split(' '), t = startBar * 4, i, p, d;
    for (i = 0; toks.length > i; i++) {
      p = toks[i].split(':'); d = parseFloat(p[1]);
      if (p[0] !== 'R') { b.add(t, inst, nn(p[0]) + (trans || 0), d * (lenMul || 0.95), vel === undefined ? 0.8 : vel); }
      t += d;
    }
  }
  function rep(arr, n) { var o = [], i; for (i = 0; n > i; i++) { o = o.concat(arr); } return o; }

  /* ---------- TRACK 1: city pop ---------- */
  function track1() {
    var b = new Builder(0.06), pass, bar, k, i;
    var F = { r: 41, v: [57, 60, 64, 67] }, G = { r: 43, v: [59, 62, 65, 69] }, E = { r: 40, v: [55, 59, 62, 67] }, A = { r: 45, v: [60, 64, 67, 71] };
    var D = { r: 38, v: [57, 60, 65, 69] }, C = { r: 36, v: [59, 64, 67, 71] };
    var CH = [F, G, E, A, F, G, E, A, D, G, C, A, D, G, C, G];
    var MA = 'C5:0.5 E5:0.5 A5:1.5 G5:0.5 E5:1 D5:0.5 G5:1 F5:0.5 D5:1 B4:1 E5:1 G5:0.5 B5:1.5 A5:0.5 G5:0.5 A5:2 R:0.5 E5:0.5 C5:1';
    var MA2 = 'C5:0.5 E5:0.5 A5:1.5 G5:0.5 E5:1 D5:0.5 G5:1 F5:0.5 D5:1 B4:1 E5:1 G5:0.5 B5:1 C6:1.5 B5:1 A5:1 E5:2';
    var MB = 'F5:1 A5:1 D6:1.5 C6:0.5 B5:1 G5:1 D5:0.5 G5:1.5 E5:1.5 G5:0.5 C6:1 B5:1 A5:1.5 G5:0.5 E5:1 D5:1';
    var MB2 = 'A5:1 D6:1 F6:1.5 E6:0.5 D6:1 B5:1 G5:0.5 D5:1.5 E5:1 G5:1 C6:1 E6:1 D6:3 R:1';
    var bassP = [[0, 0, 3], [3, 0, 1], [6, 7, 2], [8, 12, 2], [10, 7, 1], [12, 0, 2], [15, 12, 1]];
    for (pass = 0; 2 > pass; pass++) {
      var o = pass * 16;
      for (bar = 0; 16 > bar; bar++) {
        var c = CH[bar], t0 = (o + bar);
        // bass
        for (i = 0; bassP.length > i; i++) { b.add(stepBeat(b, t0, bassP[i][0]), 'fbass', c.r + bassP[i][1], bassP[i][2] * 0.25 * 0.9, bassP[i][0] === 0 ? 0.95 : 0.7); }
        // electric piano comp + sustained chord
        for (k = 0; c.v.length > k; k++) { b.add(t0 * 4, 'ep', c.v[k], 1.6, 0.42); }
        var cs = [3, 7, 10, 14];
        for (i = 0; cs.length > i; i++) { for (k = 0; c.v.length > k; k++) { b.add(stepBeat(b, t0, cs[i]), 'ep', c.v[k], 0.3, i % 2 === 0 ? 0.55 : 0.38); } }
        // strings pad
        for (k = 0; c.v.length > k; k++) { b.add(t0 * 4, 'pad', c.v[k] + 12, 4, 0.22); }
        // drums
        steps(b, t0, [0, 6, 10], 'kick', 0, 0.2, 0.95);
        if (bar % 2 === 1) { steps(b, t0, [3], 'kick', 0, 0.2, 0.6); }
        steps(b, t0, [4, 12], 'snare', 0, 0.2, 0.85);
        steps(b, t0, [0, 2, 4, 6, 8, 10, 12, 14], 'hat', 0, 0.1, [0.5, 0.3]);
        if (pass === 1) { steps(b, t0, [1, 3, 5, 7, 9, 11, 13, 15], 'hat', 0, 0.06, 0.18); }
        steps(b, t0, [14], 'ohat', 0, 0.3, 0.4);
        if (bar === 15) { steps(b, t0, [10, 12, 13, 14, 15], 'snare', 0, 0.15, [0.5, 0.6, 0.7, 0.8, 0.95]); }
        // brass stabs
        if (pass === 1) {
          if (bar % 4 === 3) { for (k = 0; c.v.length > k; k++) { b.add(stepBeat(b, t0, 12), 'brass', c.v[k] + 12, 0.45, 0.55); b.add(stepBeat(b, t0, 14), 'brass', c.v[k] + 12, 0.25, 0.5); } }
        }
      }
      mel(b, o + 0, MA, 'lead', 0, 0.8); mel(b, o + 4, MA2, 'lead', 0, 0.8);
      mel(b, o + 8, MB, 'lead', 0, 0.8); mel(b, o + 12, MB2, 'lead', 0, 0.8);
      if (pass === 1) { mel(b, o + 8, MB, 'ep', 12, 0.35, 0.8); mel(b, o + 12, MB2, 'ep', 12, 0.35, 0.8); }
    }
    return { name: '秋葉原ナイトドライブ', sub: 'Akihabara Night Drive', style: '시티팝', bpm: 108, bars: 32, ev: b.ev, gain: 1, mix: {} };
  }

  /* ---------- TRACK 2: chiptune ---------- */
  function track2() {
    var b = new Builder(0), pass, bar, i, k;
    var Am = { r: 45, v: [57, 60, 64, 69] }, F = { r: 41, v: [53, 57, 60, 65] }, C = { r: 48, v: [55, 60, 64, 67] }, G = { r: 43, v: [55, 59, 62, 67] }, E = { r: 40, v: [52, 56, 59, 64] };
    var CH = [Am, F, C, G, Am, F, C, G, F, G, Am, C, F, G, Am, E];
    var MA = 'E5:0.5 A5:0.5 C6:0.5 B5:0.5 A5:1 E5:1 C5:0.5 F5:0.5 A5:0.5 G5:0.5 F5:1 C5:1 E5:0.5 G5:0.5 C6:0.5 B5:0.5 G5:1 E5:1 D5:0.5 G5:0.5 B5:0.5 A5:0.5 G5:1 D5:1';
    var MA2 = 'E5:0.5 A5:0.5 C6:0.5 B5:0.5 A5:1 E5:1 C5:0.5 F5:0.5 A5:0.5 G5:0.5 F5:1 C5:1 E5:0.5 G5:0.5 C6:0.5 B5:0.5 G5:1 E5:1 B5:1 D6:1 G5:2';
    var MB = 'A5:1 C6:1 F6:1 E6:1 D6:1 B5:1 G5:1 D5:1 C6:1 E6:1 A6:1 G6:1 E6:2 G5:1 C6:1';
    var MB2 = 'A5:0.5 C6:0.5 F6:1 E6:0.5 C6:0.5 A5:1 B5:0.5 D6:0.5 G6:1 F6:0.5 D6:0.5 B5:1 C6:1 B5:1 A5:1 E5:1 G#5:1 B5:1 E6:2';
    var arpIdx = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 2, 1, 3, 2];
    var bassN = [0, 0, 12, 0, 0, 7, 12, 0];
    for (pass = 0; 3 > pass; pass++) {
      var o = pass * 16;
      for (bar = 0; 16 > bar; bar++) {
        var c = CH[bar], t0 = o + bar;
        for (i = 0; 16 > i; i++) { b.add(stepBeat(b, t0, i), 'arp', c.v[arpIdx[i]] + 12, 0.2, 0.55); }
        for (i = 0; 8 > i; i++) { b.add(stepBeat(b, t0, i * 2), 'cbass', c.r + bassN[i], 0.45, 0.85); }
        steps(b, t0, [0, 8], 'ckick', 0, 0.2, 0.95);
        if (bar % 2 === 1) { steps(b, t0, [10], 'ckick', 0, 0.2, 0.7); }
        steps(b, t0, [4, 12], 'csnare', 0, 0.2, 0.8);
        steps(b, t0, [0, 2, 4, 6, 8, 10, 12, 14], 'chat', 0, 0.1, [0.5, 0.3]);
        if (pass > 0) { steps(b, t0, [1, 3, 5, 7, 9, 11, 13, 15], 'chat', 0, 0.06, 0.2); }
        if (bar === 15) { steps(b, t0, [12, 13, 14, 15], 'csnare', 0, 0.15, [0.6, 0.7, 0.8, 0.95]); }
      }
      mel(b, o + 0, MA, 'pulse', 0, 0.8); mel(b, o + 4, MA2, 'pulse', 0, 0.8);
      mel(b, o + 8, MB, 'pulse', 0, 0.8); mel(b, o + 12, MB2, 'pulse', 0, 0.8);
      if (pass > 0) {
        mel(b, o + 0, MA, 'pulse2', -12, 0.5); mel(b, o + 4, MA2, 'pulse2', -12, 0.5); mel(b, o + 8, MB, 'pulse2', -12, 0.5); mel(b, o + 12, MB2, 'pulse2', -12, 0.5);
      }
      if (pass > 1) { mel(b, o + 8, MB, 'pulse2', 12, 0.35); mel(b, o + 12, MB2, 'pulse2', 12, 0.35); }
    }
    return { name: 'さくらピクセル', sub: 'Sakura Pixel', style: '칩튠', bpm: 148, bars: 48, ev: b.ev, gain: 1, mix: { cbass: 0.8 } };
  }

  /* ---------- TRACK 3: lo-fi koto ---------- */
  function track3() {
    var b = new Builder(0.18), pass, bar, i, k;
    var Dm = { r: 38, v: [53, 57, 60, 64] }, Gm = { r: 43, v: [58, 62, 65, 69] }, Bb = { r: 46, v: [57, 62, 65, 70] }, A7 = { r: 45, v: [55, 61, 64, 70] };
    var CH = rep([Dm, Gm, Bb, A7], 4);
    var M1 = 'A4:2 D5:1 Eb5:1 D5:3 R:1 Bb4:1 D5:1 A4:2 G4:2 A4:1 R:1';
    var M2 = 'A4:1.5 Bb4:0.5 A4:1 G4:1 D5:2 Bb4:2 D5:1 F5:1 G5:2 A5:2 G5:1 E5:1';
    var M3 = 'D5:1 F5:1 A5:2 G5:2 F5:1 D5:1 Bb4:1 D5:1 F5:1 A5:1 G5:1 E5:1 Bb4:2';
    var M4 = 'A4:2 D5:2 Bb4:2 D5:2 F5:2 D5:2 A4:3 R:1';
    var kotoIdx = [0, 1, 2, 3, 2, 1];
    var kotoSteps = [0, 3, 6, 8, 11, 14];
    for (pass = 0; 2 > pass; pass++) {
      var o = pass * 16;
      for (bar = 0; 16 > bar; bar++) {
        var c = CH[bar], t0 = o + bar;
        b.add(t0 * 4, 'sub', c.r, 1.5, 0.9); b.add(stepBeat(b, t0, 10), 'sub', c.r + 7, 0.9, 0.7);
        for (k = 0; c.v.length > k; k++) { b.add(t0 * 4, 'ep', c.v[k], 2.2, 0.38); b.add(stepBeat(b, t0, 10), 'ep', c.v[k], 1, 0.26); }
        for (i = 0; kotoSteps.length > i; i++) { b.add(stepBeat(b, t0, kotoSteps[i]), 'koto', c.v[kotoIdx[i]] + 12, 1.2, i === 0 ? 0.7 : 0.5); }
        if (bar % 4 === 0) { b.add(stepBeat(b, t0, 14), 'koto', 75, 1.2, 0.45); }
        steps(b, t0, [0, 10], 'lkick', 0, 0.3, 0.9);
        if (bar % 2 === 1) { steps(b, t0, [6], 'lkick', 0, 0.3, 0.5); }
        steps(b, t0, [4, 12], 'lsnare', 0, 0.2, 0.75);
        steps(b, t0, [0, 2, 4, 6, 8, 10, 12, 14], 'lhat', 0, 0.1, [0.4, 0.22, 0.3, 0.2]);
        if (pass === 1) { steps(b, t0, [7, 15], 'lhat', 0, 0.06, 0.15); }
      }
      mel(b, o + 0, M1, 'fue', 0, 0.8); mel(b, o + 4, M2, 'fue', 0, 0.8);
      mel(b, o + 8, M3, 'fue', 0, 0.8);
      mel(b, o + 12, M4, 'fue', 0, 0.8);
      if (pass === 1) { mel(b, o + 8, M3, 'koto', 12, 0.45, 0.8); mel(b, o + 0, M1, 'koto', 12, 0.4, 0.8); }
    }
    // vinyl crackle
    var t = 0, len = 32 * 4;
    while (len > t) { t += 0.15 + Math.random() * 1.1; b.add(t, 'crackle', 0, 0.03, 0.1 + Math.random() * 0.4); }
    return { name: '月見ローファイ', sub: 'Tsukimi Lo-fi', style: '로파이 · 고토', bpm: 76, bars: 32, ev: b.ev, gain: 1, mix: {} };
  }

  /* ---------- TRACK 4: denpa rocket ---------- */
  function track4() {
    var b = new Builder(0), pass, bar, i, k;
    var C = { r: 36, v: [60, 64, 67, 72] }, D = { r: 38, v: [62, 66, 69, 74] }, Bm = { r: 35, v: [59, 62, 66, 71] }, Em = { r: 40, v: [59, 64, 67, 71] }, G = { r: 43, v: [59, 62, 67, 71] };
    var CH = [C, D, Bm, Em, C, D, Bm, Em, G, D, Em, C, G, D, C, D];
    var MA = 'E5:0.5 G5:0.5 E5:0.5 C5:0.5 D5:0.5 E5:0.5 G5:1 F#5:0.5 A5:0.5 F#5:0.5 D5:0.5 E5:0.5 F#5:0.5 A5:1 D5:0.5 F#5:0.5 B5:1 A5:0.5 F#5:0.5 D5:1 G5:0.5 B5:0.5 E6:1 D6:0.5 B5:0.5 G5:1';
    var MA2 = 'E5:0.5 G5:0.5 E5:0.5 C5:0.5 D5:0.5 E5:0.5 G5:1 F#5:0.5 A5:0.5 F#5:0.5 D5:0.5 E5:0.5 F#5:0.5 A5:1 D6:1 B5:1 F#5:1 D5:1 E5:0.5 G5:0.5 B5:0.5 E6:0.5 D6:2';
    var MB = 'B5:1 D6:1 G6:1 D6:1 A5:1 D6:1 F#6:2 G6:1 E6:1 B5:1 G5:1 E6:1 C6:1 G5:1 E5:1';
    var MB2 = 'D6:1 G6:1 B6:1 G6:1 F#6:1 D6:1 A5:1 F#5:1 E6:1 G6:1 E6:1 C6:1 D6:2 R:1 A5:1';
    var arpIdx = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 2, 1, 3, 2];
    for (pass = 0; 3 > pass; pass++) {
      var o = pass * 16;
      for (bar = 0; 16 > bar; bar++) {
        var c = CH[bar], t0 = o + bar;
        for (i = 0; 16 > i; i++) { b.add(stepBeat(b, t0, i), 'pluck2', c.v[arpIdx[i]] + 12, 0.18, 0.5); }
        steps(b, t0, [2, 6, 10, 14], 'tbass', c.r + 12, 0.38, 0.8);
        steps(b, t0, [0, 4, 8, 12], 'dkick', 0, 0.2, 1);
        steps(b, t0, [4, 12], 'clap', 0, 0.2, 0.8);
        steps(b, t0, [2, 6, 10, 14], 'ohat', 0, 0.2, 0.45);
        if (pass > 0) { steps(b, t0, [1, 3, 5, 7, 9, 11, 13, 15], 'hat', 0, 0.05, 0.16); }
        for (k = 0; c.v.length > k; k++) { b.add(t0 * 4, 'pad', c.v[k], 4, 0.3); }
        if (bar % 8 === 7) { steps(b, t0, [8, 9, 10, 11, 12, 13, 14, 15], 'snare', 0, 0.12, [0.4, 0.45, 0.5, 0.55, 0.6, 0.7, 0.8, 0.95]); }
        if (bar % 8 === 0) { b.add(t0 * 4, 'crash', 0, 1.5, 0.5); }
      }
      mel(b, o + 0, MA, 'slead', 0, 0.8); mel(b, o + 4, MA2, 'slead', 0, 0.8);
      mel(b, o + 8, MB, 'slead', 0, 0.85); mel(b, o + 12, MB2, 'slead', 0, 0.85);
      if (pass > 0) { mel(b, o + 8, MB, 'slead', 12, 0.35); mel(b, o + 12, MB2, 'slead', 12, 0.35); }
    }
    return { name: '電波ロケット', sub: 'Denpa Rocket', style: '전파송 · 애니송', bpm: 172, bars: 48, ev: b.ev, gain: 1, mix: {}, duck: true };
  }

  /* ---------- TRACK 5: natsu matsuri ---------- */
  function track5() {
    var b = new Builder(0), pass, bar, i;
    var SH = 'D5:0.5 D5:0.5 E5:0.5 G5:0.5 A5:1 G5:0.5 E5:0.5 D5:0.5 E5:0.5 G5:0.5 A5:0.5 B5:1 A5:1 B5:0.5 A5:0.5 G5:0.5 E5:0.5 D5:1 E5:0.5 G5:0.5 A5:1 G5:0.5 E5:0.5 D5:2';
    var FU = 'A5:2 B5:1 D6:1 B5:2 A5:1 G5:1 E5:1 G5:1 A5:2 B5:1 A5:1 G5:2';
    var yo = [62, 64, 67, 69, 71, 74, 76];
    for (pass = 0; 2 > pass; pass++) {
      var o = pass * 16;
      for (bar = 0; 16 > bar; bar++) {
        var t0 = o + bar;
        b.add(t0 * 4, 'sub', 38, 4, 0.8);
        if (bar % 4 === 3) { b.add(t0 * 4 + 2, 'sub', 45, 2, 0.7); }
        b.add(t0 * 4, 'drone', 50, 4, 0.3); b.add(t0 * 4, 'drone', 57, 4, 0.25);
        steps(b, t0, [0, 8], 'odaiko', 0, 0.6, [1, 0.85]);
        steps(b, t0, [2, 6, 10, 11, 14], 'shime', 0, 0.2, [0.7, 0.6, 0.7, 0.5, 0.6]);
        steps(b, t0, [4, 12], 'ka', 0, 0.1, 0.7);
        steps(b, t0, [2, 6, 10, 14], 'kane', 0, 0.4, 0.4);
        if (bar % 8 === 7) { steps(b, t0, [8, 9, 10, 11, 12, 13, 14, 15], 'shime', 0, 0.12, [0.5, 0.55, 0.6, 0.65, 0.7, 0.8, 0.9, 1]); steps(b, t0, [12, 14], 'odaiko', 0, 0.6, 0.9); }
        if (bar >= 8) { if (2 > bar % 4) { b.add(stepBeat(b, t0, 0), 'koto', yo[(bar + 0) % 5] + 12, 1.2, 0.35); b.add(stepBeat(b, t0, 8), 'koto', yo[(bar + 2) % 5] + 12, 1.2, 0.3); } }
      }
      mel(b, o + 0, SH, 'shami', 0, 0.85); mel(b, o + 4, SH, 'shami', 0, 0.85);
      mel(b, o + 8, SH, 'shami', 12, 0.7); mel(b, o + 12, SH, 'shami', 0, 0.85);
      mel(b, o + 4, FU, 'fue', 0, 0.8); mel(b, o + 12, FU, 'fue', 0, 0.8);
      if (pass === 1) { mel(b, o + 8, FU, 'fue', 0, 0.75); }
    }
    return { name: '夏祭りオンライン', sub: 'Natsu Matsuri Online', style: '마츠리 · 와후', bpm: 126, bars: 32, ev: b.ev, gain: 1, mix: { sub: 0.6, odaiko: 0.8, drone: 0.8 } };
  }


  /* ---------- TRACK 6: epic rock-orchestra theme ---------- */
  function track6() {
    var b = new Builder(0), bar, i, k, si, sec, bi;
    var Am = { r: 45, v: [57, 60, 64], g: 45 }, F = { r: 41, v: [53, 57, 60], g: 41 }, C = { r: 48, v: [60, 64, 67], g: 48 }, G = { r: 43, v: [59, 62, 67], g: 43 };
    var Dm = { r: 38, v: [62, 65, 69], g: 50 }, Em = { r: 40, v: [64, 67, 71], g: 40 }, E = { r: 40, v: [64, 68, 71], g: 40 };
    var S = {
      intro: [Am, F, C, G, Am, F, C, G], verse: [Am, F, C, G, Am, F, Dm, E], pre: [Dm, F, G, G],
      cho: [F, G, Em, Am, Dm, G, C, E], brk: [Am, F, Dm, E], outro: [Am, F, G, Am]
    };
    var ORDER = ['intro', 'verse', 'pre', 'cho', 'verse', 'pre', 'cho', 'brk', 'cho', 'outro'];
    var MV = 'E5:2 D5:1 C5:1 C5:1.5 A4:0.5 C5:2 E5:2 G5:1 E5:1 D5:3 B4:1 E5:2 D5:1 C5:1 A4:1 C5:1 F5:2 F5:1.5 E5:0.5 D5:2 B4:1 G#4:1 E5:2';
    var MP = 'A4:1 D5:1 F5:2 A5:1 G5:1 F5:1 C5:1 B5:1.5 A5:0.5 G5:2 D5:0.5 G5:0.5 B5:1 D6:2';
    var MC = 'C6:2 A5:1 C6:1 B5:1.5 A5:0.5 G5:2 G5:1 B5:1 E6:2 D6:1.5 C6:0.5 A5:2 A5:1 D6:1 F6:2 E6:1.5 D6:0.5 B5:2 C6:1 E6:1 G6:2 G#5:1.5 B5:0.5 E6:2';
    var MK = 'A4:1 C5:1 E5:2 F5:2 C5:2 D5:2 F5:2 B4:2 G#4:1 E4:1';
    var startBar = 0, ch, pi = 0, finalCho = 0, cnt = {};
    for (si = 0; ORDER.length > si; si++) {
      sec = ORDER[si]; var chs = S[sec], n = chs.length, isFinal = false;
      if (sec === 'cho') { cnt.cho = (cnt.cho || 0) + 1; if (cnt.cho === 3) { isFinal = true; } }
      for (bi = 0; n > bi; bi++) {
        bar = startBar + bi; ch = chs[bi];
        var last = (bi === n - 1);
        // piano
        if (sec === 'intro' || sec === 'outro') {
          var pat = [0, 1, 2, 1, 0, 1, 2, 1];
          for (i = 0; 8 > i; i++) { b.add(bar * 4 + i * 0.5, 'piano', ch.v[pat[i]] + (i % 4 === 0 ? 0 : 0), 0.7, i === 0 ? 0.7 : 0.5); }
          b.add(bar * 4, 'piano', ch.r + 12, 3.8, 0.45);
          b.add(bar * 4, 'cello', ch.r, 4, 0.6);
          if (sec === 'outro') { if (bi === 3) { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'piano', ch.v[k], 6, 0.6); } } }
        }
        if (sec === 'verse') {
          steps(b, bar, [0, 6, 10], 'piano', 0, 0.9, 0.4);
          for (k = 0; 3 > k; k++) { b.add(bar * 4, 'piano', ch.v[k], 2.2, 0.4); }
          b.add(bar * 4, 'piano', ch.r + 12, 3.8, 0.35);
        }
        if (sec === 'pre') { for (i = 0; 8 > i; i++) { b.add(bar * 4 + i * 0.5, 'piano', ch.v[i % 3] + 12, 0.45, i % 2 === 0 ? 0.5 : 0.35); } }
        if (sec === 'cho') { for (i = 0; 8 > i; i++) { b.add(bar * 4 + i * 0.5, 'piano', ch.v[i % 3] + 12, 0.45, 0.26); } }
        if (sec === 'brk') { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'piano', ch.v[k] - 12, 4, 0.5); } }
        // strings
        if (sec === 'intro') { if (bi >= 4) { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'strings', ch.v[k], 4, 0.3 + 0.03 * (bi - 4)); } } }
        if (sec === 'verse') { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'strings', ch.v[k] - 12, 4, 0.22); } }
        if (sec === 'pre') { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'strings', ch.v[k], 4, 0.3 + 0.07 * bi); } }
        if (sec === 'cho') { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'strings', ch.v[k], 4, 0.34); } b.add(bar * 4, 'strings', ch.v[2] + 12, 4, 0.22); }
        if (sec === 'brk') { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'strings', ch.v[k], 4, 0.25 + 0.06 * bi); } }
        if (sec === 'outro') { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'strings', ch.v[k] - 12, 4, 0.3); } }
        // bass
        if (sec === 'verse') { for (i = 0; 8 > i; i++) { b.add(bar * 4 + i * 0.5, 'rbass', ch.r, 0.4, i % 2 === 0 ? 0.75 : 0.55); } }
        if (sec === 'pre') { b.add(bar * 4, 'rbass', ch.r, 3.8, 0.8); }
        if (sec === 'cho') { var bp = [0, 0, 12, 0, 0, 12, 0, 7]; for (i = 0; 8 > i; i++) { b.add(bar * 4 + i * 0.5, 'rbass', ch.r + bp[i], 0.4, i % 2 === 0 ? 0.9 : 0.65); } }
        // drums
        if (sec === 'verse') { steps(b, bar, [0, 10], 'kick', 0, 0.2, 0.7); steps(b, bar, [4, 12], 'snare', 0, 0.2, 0.55); steps(b, bar, [0, 2, 4, 6, 8, 10, 12, 14], 'hat', 0, 0.1, [0.4, 0.25]); }
        if (sec === 'pre') {
          steps(b, bar, [0, 8], 'kick', 0, 0.2, 0.8);
          if (2 > bi) { steps(b, bar, [0, 2, 4, 6, 8, 10, 12, 14], 'snare', 0, 0.12, 0.3 + 0.12 * bi); }
          else { steps(b, bar, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15], 'snare', 0, 0.08, 0.4 + 0.12 * (bi - 2)); }
        }
        if (sec === 'cho') {
          steps(b, bar, [0, 6, 8, 10], 'kick', 0, 0.2, 1); steps(b, bar, [4, 12], 'snare', 0, 0.2, 0.95);
          steps(b, bar, [0, 2, 4, 6, 8, 10, 12, 14], 'ohat', 0, 0.15, [0.35, 0.22]);
          if (bi === 0) { b.add(bar * 4, 'crash', 0, 1.5, 0.6); }
          if (last) { steps(b, bar, [8, 10, 12, 13, 14, 15], 'tom', 0, 0.2, 0.8); b.add(bar * 4 + 2, 'tom', 55, 0.4, 0.8); }
        }
        if (sec === 'brk') { steps(b, bar, [0], 'kick', 0, 0.2, 0.6); steps(b, bar, [8], 'snare', 0, 0.2, 0.6); if (bi === 3) { steps(b, bar, [8, 10, 12, 13, 14, 15], 'snare', 0, 0.1, [0.5, 0.55, 0.6, 0.7, 0.85, 1]); } }
        if (sec === 'intro') { if (bi === 7) { steps(b, bar, [8, 9, 10, 11, 12, 13, 14, 15], 'timp', 0, 0.2, [0.4, 0.45, 0.5, 0.55, 0.65, 0.75, 0.85, 1]); } if (bi === 3) { steps(b, bar, [0], 'timp', 0, 0.3, 0.6); } }
        if (sec === 'outro') { if (bi === 3) { steps(b, bar, [0], 'timp', 0, 0.5, 0.8); } }
        // guitar + horn + choir (chorus)
        if (sec === 'cho') {
          var gn = [ch.g, ch.g + 7, ch.g + 12];
          for (k = 0; 3 > k; k++) { b.add(bar * 4, 'dguitar', gn[k], 1.45, 0.62); b.add(bar * 4 + 1.5, 'dguitar', gn[k], 0.4, 0.5); b.add(bar * 4 + 2, 'dguitar', gn[k], 1.9, 0.6); }
          if (bi % 4 === 0) { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'horn', ch.v[k] + 12, 3.8, 0.34); } }
          if (isFinal) { for (k = 0; 3 > k; k++) { b.add(bar * 4, 'choir', ch.v[k] + 12, 4, 0.34); } }
        }
      }
      // melodies
      if (sec === 'verse') { mel(b, startBar, MV, 'violin', 0, 0.8); }
      if (sec === 'pre') { mel(b, startBar, MP, 'violin', 0, 0.85); }
      if (sec === 'cho') { mel(b, startBar, MC, 'violin', 0, 0.95); mel(b, startBar, MC, 'horn', -12, 0.3, 0.9); if (isFinal) { mel(b, startBar, MC, 'violin', 12, 0.4, 0.9); } }
      if (sec === 'brk') { mel(b, startBar, MK, 'piano', 0, 0.8); }
      startBar += n;
    }
    return { name: '灰の誓い', sub: 'Ashen Oath', style: '오케스트라 록 · 테마곡', bpm: 110, bars: 64, ev: b.ev, gain: 1, mix: {}, loops: 1 };
  }


  /* ---------- TRACK 7: showa idol pop bounce ---------- */
  function track7() {
    var b = new Builder(0), pass, bar, i, k;
    var G = { r: 43, v: [59, 62, 67] }, Em = { r: 40, v: [59, 64, 67] }, C = { r: 48, v: [60, 64, 67] }, D = { r: 38, v: [62, 66, 69] }, Bm = { r: 47, v: [59, 62, 66] };
    var CH = [G, Em, C, D, G, Em, C, D, C, D, Bm, Em, C, D, G, G];
    var MA = 'D5:0.5 G5:0.5 B5:0.5 D6:0.5 B5:1 G5:1 B5:0.5 E6:0.5 D6:0.5 B5:0.5 G5:1 E5:1 C6:0.5 E6:0.5 G6:0.5 E6:0.5 C6:1 G5:1 A5:0.5 D6:0.5 F#6:0.5 D6:0.5 A5:1 F#5:1 D5:0.5 G5:0.5 B5:0.5 D6:0.5 G6:1 D6:1 B5:0.5 E6:0.5 G6:0.5 E6:0.5 B5:1 G5:1 E6:0.5 G6:0.5 E6:0.5 C6:0.5 D6:1 E6:1 F#6:0.5 E6:0.5 D6:0.5 A5:0.5 D6:2';
    var MB = 'E6:1 G6:0.5 E6:0.5 C6:2 D6:1 F#6:0.5 A5:0.5 D6:2 D6:1 F#6:0.5 D6:0.5 B5:2 E6:1 G6:0.5 B5:0.5 E6:2 E6:0.5 E6:0.5 G6:1 E6:0.5 C6:0.5 E6:1 D6:0.5 D6:0.5 F#6:1 D6:0.5 A5:0.5 D6:1 G6:1 B5:0.5 D6:0.5 G6:2 D6:1 B5:1 G5:2';
    for (pass = 0; 2 > pass; pass++) {
      var o = pass * 16;
      for (bar = 0; 16 > bar; bar++) {
        var c = CH[bar], t0 = o + bar, bp = [0, 12, 0, 12, 0, 12, 0, 7];
        for (i = 0; 8 > i; i++) { b.add(t0 * 4 + i * 0.5, 'fbass', c.r + bp[i], 0.3, i % 2 === 0 ? 0.85 : 0.6); }
        for (i = 0; 4 > i; i++) { for (k = 0; 3 > k; k++) { b.add(t0 * 4 + i + 0.5, 'pon', c.v[k], 0.22, 0.5); } }
        for (k = 0; 3 > k; k++) { b.add(t0 * 4, 'pad', c.v[k] + 12, 4, 0.14); }
        steps(b, t0, [0, 8, 10], 'kick', 0, 0.2, [0.9, 0.9, 0.55]);
        steps(b, t0, [4, 12], 'snare', 0, 0.2, 0.7); steps(b, t0, [4, 12], 'clap', 0, 0.2, 0.7);
        steps(b, t0, [0, 2, 4, 6, 8, 10, 12, 14], 'hat', 0, 0.1, [0.45, 0.28]);
        steps(b, t0, [1, 3, 5, 7, 9, 11, 13, 15], 'chat', 0, 0.05, 0.12);
        if (bar % 4 === 3) { steps(b, t0, [12, 14, 15], 'snare', 0, 0.12, [0.5, 0.6, 0.8]); }
        if (pass === 1) { if (bar % 4 === 3) { for (k = 0; 3 > k; k++) { b.add(stepBeat(b, t0, 12), 'brass', c.v[k] + 12, 0.4, 0.5); } } }
        if (pass === 0) { steps(b, t0, [1, 5, 9, 13], 'xylo', c.v[1] + 12, 0.3, 0.3); }
      }
      mel(b, o + 0, MA, 'rlead', 0, 0.8, 0.7); mel(b, o + 8, MB, 'rlead', 0, 0.8, 0.7);
      mel(b, o + 8, MB, 'xylo', 12, 0.4, 0.5);
      if (pass === 1) { mel(b, o + 0, MA, 'xylo', 12, 0.4, 0.5); }
    }
    return { name: '昭和ポップ・バウンス', sub: 'Showa Pop Bounce', style: '쇼와 팝 · 통통', bpm: 124, bars: 32, ev: b.ev, gain: 1, mix: {} };
  }

  /* ---------- TRACK 8: ponpoko swing ---------- */
  function track8() {
    var b = new Builder(0), pass, bar, i, k;
    var CD = {
      F: { w: [41, 45, 48, 45], v: [57, 60, 62, 65] }, D7: { w: [38, 42, 45, 48], v: [54, 57, 60, 62] }, Gm: { w: [43, 46, 50, 46], v: [58, 62, 65, 67] },
      C7: { w: [48, 52, 55, 52], v: [55, 58, 60, 64] }, Bb: { w: [46, 50, 53, 50], v: [58, 62, 65, 67] }, Bbm: { w: [46, 49, 53, 49], v: [58, 61, 65, 67] }
    };
    var SEQ = ['F', 'D7', 'Gm', 'C7', 'F', 'D7', 'Gm', 'C7', 'Bb', 'Bbm', 'F', 'D7', 'Gm', 'C7', 'F', 'C7'];
    var MA = 'A5:0.667 G5:0.333 F5:0.667 A5:0.333 C6:1 A5:1 D6:0.667 C6:0.333 A5:0.667 F#5:0.333 A5:1 D6:1 Bb5:0.667 A5:0.333 G5:0.667 Bb5:0.333 D6:1 Bb5:1 E6:1 D6:0.667 C6:0.333 Bb5:1 G5:1 C6:0.667 D6:0.333 C6:0.667 A5:0.333 F5:1 A5:1 A5:0.667 C6:0.333 D6:0.667 F#6:0.333 E6:1 D6:1 D6:0.667 Bb5:0.333 G5:0.667 Bb5:0.333 D6:1 F6:1 E6:0.667 D6:0.333 C6:1 Bb5:1 G5:1';
    var MB = 'D6:1 F6:0.667 D6:0.333 Bb5:2 Db6:1 F6:0.667 Db6:0.333 Bb5:2 C6:0.667 A5:0.333 C6:0.667 F6:0.333 A5:2 A5:0.667 D6:0.333 F#6:1 E6:0.667 D6:0.333 C6:1 Bb5:1 D6:1 G6:1 F6:1 E6:0.667 G6:0.333 E6:0.667 C6:0.333 Bb5:2 A5:1 C6:1 F6:2 G5:0.667 Bb5:0.333 E6:1 C6:2';
    for (pass = 0; 2 > pass; pass++) {
      var o = pass * 16;
      for (bar = 0; 16 > bar; bar++) {
        var c = CD[SEQ[bar]], t0 = (o + bar) * 4;
        for (i = 0; 4 > i; i++) { b.add(t0 + i, 'pizz', c.w[i], 0.8, 0.8); }
        steps(b, o + bar, [0, 8], 'lkick', 0, 0.3, 0.55);
        b.add(t0 + 1, 'lsnare', 0, 0.2, 0.5); b.add(t0 + 3, 'lsnare', 0, 0.2, 0.5);
        for (i = 0; 4 > i; i++) { b.add(t0 + i, 'lhat', 0, 0.1, 0.3); }
        b.add(t0 + 1.667, 'lhat', 0, 0.1, 0.25); b.add(t0 + 3.667, 'lhat', 0, 0.1, 0.25);
        for (k = 0; 4 > k; k++) { b.add(t0, 'ep', c.v[k], 0.45, 0.4); b.add(t0 + 1.667, 'ep', c.v[k], 0.4, 0.34); }
      }
      mel(b, o + 0, MA, 'xylo', 0, 0.85, 0.7); mel(b, o + 8, MB, 'xylo', 0, 0.85, 0.7);
      if (pass === 1) { mel(b, o + 0, MA, 'rlead', 0, 0.3, 0.6); mel(b, o + 8, MB, 'rlead', 0, 0.3, 0.6); }
    }
    return { name: 'ぽんぽこスイング', sub: 'Ponpoko Swing', style: '레트로 스윙 · 만화풍', bpm: 132, bars: 32, ev: b.ev, gain: 1, mix: {} };
  }

  var BUILD = [track1, track2, track3, track4, track5, track6, track7, track8];
  var INFO = [
    { name: '秋葉原ナイトドライブ', sub: 'Akihabara Night Drive', style: '시티팝' },
    { name: 'さくらピクセル', sub: 'Sakura Pixel', style: '칩튠' },
    { name: '月見ローファイ', sub: 'Tsukimi Lo-fi', style: '로파이 · 고토' },
    { name: '電波ロケット', sub: 'Denpa Rocket', style: '전파송 · 애니송' },
    { name: '夏祭りオンライン', sub: 'Natsu Matsuri Online', style: '마츠리 · 와후' },
    { name: '灰の誓い', sub: 'Ashen Oath', style: '오케스트라 록 · 테마곡' },
    { name: '昭和ポップ・バウンス', sub: 'Showa Pop Bounce', style: '쇼와 팝 · 통통' },
    { name: 'ぽんぽこスイング', sub: 'Ponpoko Swing', style: '레트로 스윙 · 만화풍' }
  ];

  /* ---------- synthesis ---------- */
  var MIXD = { kick: 0.9, snare: 0.55, hat: 0.22, ohat: 0.2, clap: 0.5, fbass: 0.55, ep: 0.3, pad: 0.16, brass: 0.2, lead: 0.3,
    ckick: 0.8, csnare: 0.45, chat: 0.16, cbass: 0.5, arp: 0.14, pulse: 0.2, pulse2: 0.14,
    sub: 0.55, koto: 0.45, lkick: 0.8, lsnare: 0.4, lhat: 0.22, fue: 0.4, crackle: 0.5,
    dkick: 0.9, tbass: 0.4, pluck2: 0.2, slead: 0.22, crash: 0.3,
    odaiko: 1, shime: 0.4, ka: 0.4, kane: 0.2, shami: 0.5, drone: 0.2,
    piano: 0.4, strings: 0.3, violin: 0.34, cello: 0.35, dguitar: 0.3, horn: 0.24, choir: 0.24, timp: 0.7, tom: 0.6, rbass: 0.5,
    rlead: 0.3, pon: 0.3, xylo: 0.4, pizz: 0.6 };
  var REVD = { ep: 0.25, pad: 0.35, brass: 0.12, lead: 0.2, snare: 0.15, koto: 0.45, fue: 0.5, lsnare: 0.3, slead: 0.2, pluck2: 0.15, shami: 0.2, odaiko: 0.2, kane: 0.3, clap: 0.2, crash: 0.3, pulse: 0.05,
    piano: 0.3, strings: 0.4, violin: 0.3, cello: 0.2, dguitar: 0.1, horn: 0.3, choir: 0.5, timp: 0.35, tom: 0.2, xylo: 0.2, pon: 0.1, rlead: 0.1, pizz: 0.05 };
  var DUCKED = { pad: 1, tbass: 1, pluck2: 1 };

  function adsr(p, t, dur, a, d, s, r, pk) {
    var sl = Math.max(0.0001, pk * s), te = t + Math.max(dur, a + d);
    p.setValueAtTime(0.0001, t); p.linearRampToValueAtTime(pk, t + a); p.linearRampToValueAtTime(sl, t + a + d);
    p.setValueAtTime(sl, te); p.linearRampToValueAtTime(0.0001, te + r);
    return te + r;
  }
  function osc(c, type, f, t, end, dst, det) {
    var o = c.createOscillator(); o.type = type; o.frequency.value = f; if (det) { o.detune.value = det; }
    o.connect(dst); o.start(t); o.stop(end + 0.05); return o;
  }
  function noiseSrc(c, t, dur, dst) {
    var s = c.createBufferSource(); s.buffer = c.nb; s.loop = true; s.connect(dst); s.start(t, Math.random() * 1.5); s.stop(t + dur + 0.05); return s;
  }
  function pulseWave(c, duty) {
    if (!c.pw) { c.pw = {}; }
    if (!c.pw[duty]) {
      var n = 48, re = new Float32Array(n), im = new Float32Array(n), i;
      for (i = 1; n > i; i++) { re[i] = (2 / (i * Math.PI)) * Math.sin(i * Math.PI * duty); }
      c.pw[duty] = c.createPeriodicWave(re, im);
    }
    return c.pw[duty];
  }
  function ksBuf(c, m, bright, decay) {
    var key = m + '_' + bright + '_' + decay;
    if (!c.ks) { c.ks = {}; }
    if (c.ks[key]) { return c.ks[key]; }
    var sr = c.sampleRate, f = mtof(m), N = Math.max(2, Math.round(sr / f)), len = Math.floor(sr * 2.2), buf = c.createBuffer(1, len, sr), d = buf.getChannelData(0), i, prev = 0, pk = 0.0001;
    for (i = 0; N > i; i++) { prev = prev * (1 - bright) + (Math.random() * 2 - 1) * bright; d[i] = prev; }
    for (i = N; len > i; i++) { d[i] = decay * 0.5 * (d[i - N] + (i - N - 1 >= 0 ? d[i - N - 1] : d[i - N])); }
    for (i = 0; len > i; i++) { if (Math.abs(d[i]) > pk) { pk = Math.abs(d[i]); } }
    for (i = 0; len > i; i++) { d[i] = d[i] / pk; }
    c.ks[key] = buf; return buf;
  }
  function pluckVoice(c, dst, t, d, m, v, bright, decay, rel, lp) {
    var s = c.createBufferSource(); s.buffer = ksBuf(c, m, bright, decay);
    var g = c.createGain(), f = c.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = lp || 6000;
    g.gain.setValueAtTime(v, t); g.gain.setValueAtTime(v, t + Math.max(0.05, d)); g.gain.linearRampToValueAtTime(0.0001, t + Math.max(0.05, d) + rel);
    s.connect(f); f.connect(g); g.connect(dst); s.start(t); s.stop(t + Math.max(0.05, d) + rel + 0.05);
  }

  var V = {};
  // drums
  V.kick = function (c, dst, t, d, m, v) {
    var o = c.createOscillator(), g = c.createGain(); o.type = 'sine';
    o.frequency.setValueAtTime(165, t); o.frequency.exponentialRampToValueAtTime(44, t + 0.11);
    g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.32);
    o.connect(g); g.connect(dst); o.start(t); o.stop(t + 0.36);
  };
  V.dkick = function (c, dst, t, d, m, v) {
    var o = c.createOscillator(), g = c.createGain(); o.type = 'sine';
    o.frequency.setValueAtTime(190, t); o.frequency.exponentialRampToValueAtTime(48, t + 0.08);
    g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.24);
    o.connect(g); g.connect(dst); o.start(t); o.stop(t + 0.28);
  };
  V.lkick = function (c, dst, t, d, m, v) {
    var o = c.createOscillator(), g = c.createGain(), f = c.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = 400; o.type = 'sine';
    o.frequency.setValueAtTime(120, t); o.frequency.exponentialRampToValueAtTime(48, t + 0.14);
    g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.4);
    o.connect(f); f.connect(g); g.connect(dst); o.start(t); o.stop(t + 0.45);
  };
  V.ckick = function (c, dst, t, d, m, v) {
    var o = c.createOscillator(), g = c.createGain(); o.type = 'square';
    o.frequency.setValueAtTime(150, t); o.frequency.exponentialRampToValueAtTime(40, t + 0.09);
    g.gain.setValueAtTime(v * 0.6, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.12);
    o.connect(g); g.connect(dst); o.start(t); o.stop(t + 0.15);
  };
  function snareGen(c, dst, t, v, fc, tone, len) {
    var n = c.createGain(), bp = c.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = fc; bp.Q.value = 0.8;
    n.gain.setValueAtTime(v, t); n.gain.exponentialRampToValueAtTime(0.001, t + len);
    noiseSrc(c, t, len, bp); bp.connect(n); n.connect(dst);
    if (tone) {
      var o = c.createOscillator(), g = c.createGain(); o.type = 'triangle'; o.frequency.setValueAtTime(tone, t); o.frequency.exponentialRampToValueAtTime(tone * 0.7, t + 0.08);
      g.gain.setValueAtTime(v * 0.5, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.12); o.connect(g); g.connect(dst); o.start(t); o.stop(t + 0.15);
    }
  }
  V.snare = function (c, dst, t, d, m, v) { snareGen(c, dst, t, v * 0.7, 1900, 190, 0.18); };
  V.lsnare = function (c, dst, t, d, m, v) { snareGen(c, dst, t, v * 0.55, 1500, 170, 0.2); };
  V.csnare = function (c, dst, t, d, m, v) { snareGen(c, dst, t, v * 0.5, 3200, 0, 0.1); };
  V.clap = function (c, dst, t, d, m, v) {
    var i;
    for (i = 0; 3 > i; i++) {
      var n = c.createGain(), bp = c.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 1300; bp.Q.value = 1.2;
      n.gain.setValueAtTime(v * 0.6, t + i * 0.012); n.gain.exponentialRampToValueAtTime(0.001, t + i * 0.012 + (i === 2 ? 0.14 : 0.02));
      noiseSrc(c, t + i * 0.012, 0.16, bp); bp.connect(n); n.connect(dst);
    }
  };
  function hatGen(c, dst, t, v, len, fc) {
    var n = c.createGain(), hp = c.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = fc;
    n.gain.setValueAtTime(v, t); n.gain.exponentialRampToValueAtTime(0.001, t + len);
    noiseSrc(c, t, len, hp); hp.connect(n); n.connect(dst);
  }
  V.hat = function (c, dst, t, d, m, v) { hatGen(c, dst, t, v, 0.04, 7500); };
  V.ohat = function (c, dst, t, d, m, v) { hatGen(c, dst, t, v, 0.22, 7000); };
  V.lhat = function (c, dst, t, d, m, v) { hatGen(c, dst, t, v, 0.05, 6000); };
  V.chat = function (c, dst, t, d, m, v) { hatGen(c, dst, t, v, 0.025, 9000); };
  V.crash = function (c, dst, t, d, m, v) { hatGen(c, dst, t, v, 1.4, 5000); };
  V.crackle = function (c, dst, t, d, m, v) { hatGen(c, dst, t, v * 0.5, 0.012, 3000); };
  V.odaiko = function (c, dst, t, d, m, v) {
    var o = c.createOscillator(), g = c.createGain(); o.type = 'sine';
    o.frequency.setValueAtTime(95, t); o.frequency.exponentialRampToValueAtTime(40, t + 0.15);
    g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.8);
    o.connect(g); g.connect(dst); o.start(t); o.stop(t + 0.85);
    var n = c.createGain(), lp = c.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 500;
    n.gain.setValueAtTime(v * 0.5, t); n.gain.exponentialRampToValueAtTime(0.001, t + 0.06); noiseSrc(c, t, 0.08, lp); lp.connect(n); n.connect(dst);
  };
  V.shime = function (c, dst, t, d, m, v) {
    var o = c.createOscillator(), g = c.createGain(); o.type = 'triangle';
    o.frequency.setValueAtTime(260, t); o.frequency.exponentialRampToValueAtTime(170, t + 0.07);
    g.gain.setValueAtTime(v * 0.6, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.16); o.connect(g); g.connect(dst); o.start(t); o.stop(t + 0.2);
    snareGen(c, dst, t, v * 0.35, 2300, 0, 0.05);
  };
  V.ka = function (c, dst, t, d, m, v) { snareGen(c, dst, t, v * 0.5, 2800, 0, 0.03); };
  V.kane = function (c, dst, t, d, m, v) {
    var g = c.createGain(), i, pr = [1, 2.74, 4.1];
    g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.45); g.connect(dst);
    for (i = 0; 3 > i; i++) { osc(c, 'sine', 1480 * pr[i], t, t + 0.5, g); }
  };
  // bass
  V.fbass = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.frequency.setValueAtTime(900, t); lp.frequency.exponentialRampToValueAtTime(380, t + 0.15);
    end = adsr(g.gain, t, d, 0.004, 0.12, 0.55, 0.06, v * 0.7);
    osc(c, 'sawtooth', f, t, end, lp); osc(c, 'triangle', f, t, end, lp); lp.connect(g); g.connect(dst);
  };
  V.cbass = function (c, dst, t, d, m, v) {
    var g = c.createGain(), end = adsr(g.gain, t, d, 0.002, 0.04, 0.8, 0.03, v * 0.7);
    osc(c, 'triangle', mtof(m), t, end, g); g.connect(dst);
  };
  V.sub = function (c, dst, t, d, m, v) {
    var g = c.createGain(), end = adsr(g.gain, t, d, 0.01, 0.1, 0.8, 0.15, v * 0.7);
    osc(c, 'sine', mtof(m), t, end, g); g.connect(dst);
  };
  V.tbass = function (c, dst, t, d, m, v) {
    var f = mtof(m - 12), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.frequency.setValueAtTime(1600, t); lp.frequency.exponentialRampToValueAtTime(300, t + 0.2);
    end = adsr(g.gain, t, d, 0.003, 0.08, 0.6, 0.04, v * 0.7);
    osc(c, 'sawtooth', f, t, end, lp); osc(c, 'square', f, t, end, lp, 4); lp.connect(g); g.connect(dst);
  };
  // keys / pads / leads
  V.ep = function (c, dst, t, d, m, v) {
    var f = mtof(m), o = c.createOscillator(), mo = c.createOscillator(), mg = c.createGain(), g = c.createGain(), end;
    o.frequency.value = f; mo.frequency.value = f;
    mg.gain.setValueAtTime(f * 1.4, t); mg.gain.exponentialRampToValueAtTime(f * 0.12, t + 0.35);
    mo.connect(mg); mg.connect(o.frequency);
    end = adsr(g.gain, t, d, 0.004, 0.6, 0.3, 0.3, v * 0.45);
    o.connect(g); g.connect(dst); o.start(t); o.stop(end + 0.05); mo.start(t); mo.stop(end + 0.05);
  };
  V.pad = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.frequency.value = 1300;
    end = adsr(g.gain, t, d, 0.35, 0.3, 0.8, 0.6, v * 0.25);
    osc(c, 'sawtooth', f, t, end, lp, -9); osc(c, 'sawtooth', f, t, end, lp, 0); osc(c, 'sawtooth', f, t, end, lp, 9);
    lp.connect(g); g.connect(dst);
  };
  V.drone = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.frequency.value = 700;
    end = adsr(g.gain, t, d, 0.4, 0.3, 0.9, 0.5, v * 0.2);
    osc(c, 'sawtooth', f, t, end, lp, -6); osc(c, 'sawtooth', f, t, end, lp, 6); lp.connect(g); g.connect(dst);
  };
  V.brass = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.Q.value = 2;
    lp.frequency.setValueAtTime(500, t); lp.frequency.exponentialRampToValueAtTime(3800, t + 0.06); lp.frequency.exponentialRampToValueAtTime(1800, t + 0.3);
    end = adsr(g.gain, t, d, 0.01, 0.1, 0.7, 0.08, v * 0.3);
    osc(c, 'sawtooth', f, t, end, lp, -7); osc(c, 'sawtooth', f, t, end, lp, 0); osc(c, 'sawtooth', f, t, end, lp, 7);
    lp.connect(g); g.connect(dst);
  };
  V.lead = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end, lfo = c.createOscillator(), lg = c.createGain(); lp.type = 'lowpass'; lp.frequency.value = 3600;
    end = adsr(g.gain, t, d, 0.01, 0.1, 0.8, 0.1, v * 0.3);
    var o1 = osc(c, 'sawtooth', f, t, end, lp, -6), o2 = osc(c, 'sawtooth', f, t, end, lp, 6);
    lfo.frequency.value = 5.2; lg.gain.setValueAtTime(0, t); lg.gain.linearRampToValueAtTime(f * 0.006, t + 0.3); lfo.connect(lg); lg.connect(o1.frequency); lg.connect(o2.frequency); lfo.start(t); lfo.stop(end + 0.05);
    lp.connect(g); g.connect(dst);
  };
  function pulseVoice(c, dst, t, d, m, v, duty, vib) {
    var f = mtof(m), g = c.createGain(), end = adsr(g.gain, t, d, 0.004, 0.05, 0.8, 0.04, v * 0.3), o = c.createOscillator();
    o.setPeriodicWave(pulseWave(c, duty)); o.frequency.value = f;
    if (vib) { var lfo = c.createOscillator(), lg = c.createGain(); lfo.frequency.value = 6; lg.gain.setValueAtTime(0, t); lg.gain.setValueAtTime(0, t + 0.12); lg.gain.linearRampToValueAtTime(f * 0.007, t + 0.2); lfo.connect(lg); lg.connect(o.frequency); lfo.start(t); lfo.stop(end + 0.05); }
    o.connect(g); g.connect(dst); o.start(t); o.stop(end + 0.05);
  }
  V.pulse = function (c, dst, t, d, m, v) { pulseVoice(c, dst, t, d, m, v, 0.25, true); };
  V.pulse2 = function (c, dst, t, d, m, v) { pulseVoice(c, dst, t, d, m, v, 0.5, false); };
  V.arp = function (c, dst, t, d, m, v) { pulseVoice(c, dst, t, Math.min(d, 0.18), m, v * 0.7, 0.125, false); };
  V.pluck2 = function (c, dst, t, d, m, v) { pulseVoice(c, dst, t, Math.min(d, 0.12), m, v * 0.8, 0.25, false); };
  V.slead = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end, dets = [-16, -8, 0, 8, 16], i; lp.type = 'lowpass'; lp.frequency.value = 7000;
    end = adsr(g.gain, t, d, 0.008, 0.08, 0.85, 0.1, v * 0.2);
    for (i = 0; 5 > i; i++) { osc(c, 'sawtooth', f, t, end, lp, dets[i]); }
    lp.connect(g); g.connect(dst);
  };
  V.koto = function (c, dst, t, d, m, v) { pluckVoice(c, dst, t, d * 0.5, m, v * 0.8, 0.45, 0.9985, 0.5, 5000); };
  V.shami = function (c, dst, t, d, m, v) {
    pluckVoice(c, dst, t, d * 0.45, m, v * 0.85, 1, 0.996, 0.12, 4200);
    snareGen(c, dst, t, v * 0.12, 3000, 0, 0.02);
  };
  V.fue = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), end = adsr(g.gain, t, d, 0.07, 0.1, 0.85, 0.14, v * 0.3), lfo = c.createOscillator(), lg = c.createGain();
    var o1 = osc(c, 'sine', f, t, end, g), o2 = osc(c, 'triangle', f * 2, t, end, g);
    lfo.frequency.value = 5; lg.gain.setValueAtTime(0, t); lg.gain.setValueAtTime(0, t + 0.2); lg.gain.linearRampToValueAtTime(f * 0.007, t + 0.5); lfo.connect(lg); lg.connect(o1.frequency); lg.connect(o2.frequency); lfo.start(t); lfo.stop(end + 0.05);
    var ng = c.createGain(), bp = c.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = f * 2; bp.Q.value = 4;
    ng.gain.setValueAtTime(0.0001, t); ng.gain.linearRampToValueAtTime(v * 0.05, t + 0.05); ng.gain.linearRampToValueAtTime(v * 0.015, t + 0.3); ng.gain.linearRampToValueAtTime(0.0001, end);
    noiseSrc(c, t, end - t, bp); bp.connect(ng); ng.connect(dst);
    g.connect(dst);
  };


  // orchestral / rock voices
  V.piano = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end, hv = [1, 0.42, 0.2], i;
    end = adsr(g.gain, t, d + 0.5, 0.003, 1.5, 0.18, 0.5, v * 0.5);
    for (i = 0; 3 > i; i++) { var pg = c.createGain(); pg.gain.value = hv[i]; osc(c, 'sine', f * (i + 1) * (1 + 0.0004 * i * i), t, end, pg); pg.connect(g); }
    lp.type = 'lowpass'; lp.frequency.value = 5200; g.connect(lp); lp.connect(dst);
  };
  V.strings = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end, dets = [-10, 0, 10], i;
    lp.type = 'lowpass'; lp.frequency.value = 2600;
    end = adsr(g.gain, t, d, 0.3, 0.3, 0.85, 0.6, v * 0.25);
    for (i = 0; 3 > i; i++) { osc(c, 'sawtooth', f, t, end, lp, dets[i]); }
    lp.connect(g); g.connect(dst);
  };
  V.violin = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end, lfo = c.createOscillator(), lg = c.createGain();
    lp.type = 'lowpass'; lp.frequency.value = 4600; lp.Q.value = 0.7;
    end = adsr(g.gain, t, d, 0.06, 0.12, 0.85, 0.16, v * 0.3);
    var o1 = osc(c, 'sawtooth', f, t, end, lp, -4), o2 = osc(c, 'sawtooth', f, t, end, lp, 5);
    o1.detune.setValueAtTime(-45, t); o1.detune.linearRampToValueAtTime(-4, t + 0.07); o2.detune.setValueAtTime(-36, t); o2.detune.linearRampToValueAtTime(5, t + 0.07);
    lfo.frequency.value = 5.6; lg.gain.setValueAtTime(0, t); lg.gain.setValueAtTime(0, t + 0.15); lg.gain.linearRampToValueAtTime(f * 0.009, t + 0.4);
    lfo.connect(lg); lg.connect(o1.frequency); lg.connect(o2.frequency); lfo.start(t); lfo.stop(end + 0.05);
    lp.connect(g); g.connect(dst);
  };
  V.cello = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.frequency.value = 800;
    end = adsr(g.gain, t, d, 0.12, 0.2, 0.9, 0.3, v * 0.3);
    osc(c, 'sawtooth', f, t, end, lp, -5); osc(c, 'sawtooth', f, t, end, lp, 5); lp.connect(g); g.connect(dst);
  };
  V.horn = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.frequency.value = 1500;
    end = adsr(g.gain, t, d, 0.1, 0.2, 0.8, 0.3, v * 0.3);
    osc(c, 'sawtooth', f, t, end, lp, -6); osc(c, 'sawtooth', f, t, end, lp, 6); lp.connect(g); g.connect(dst);
  };
  V.dguitar = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), ws = c.createWaveShaper(), pre = c.createGain(), lp = c.createBiquadFilter(), hp = c.createBiquadFilter(), end, n = 512, cur = new Float32Array(n), i, x;
    for (i = 0; n > i; i++) { x = (i / (n - 1)) * 2 - 1; cur[i] = ((1 + 35) * x) / (1 + 35 * Math.abs(x)); }
    ws.curve = cur; pre.gain.value = 0.6; lp.type = 'lowpass'; lp.frequency.value = 3200; hp.type = 'highpass'; hp.frequency.value = 80;
    end = adsr(g.gain, t, d, 0.004, 0.15, 0.7, 0.08, v * 0.3);
    osc(c, 'sawtooth', f, t, end, pre, -5); osc(c, 'sawtooth', f, t, end, pre, 6);
    pre.connect(ws); ws.connect(hp); hp.connect(lp); lp.connect(g); g.connect(dst);
  };
  V.choir = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), mix = c.createGain(), src = c.createGain(), end, fm = [[800, 3], [1150, 1.8]], i;
    end = adsr(g.gain, t, d, 0.5, 0.3, 0.85, 0.8, v * 0.3);
    osc(c, 'sawtooth', f, t, end, src, -8); osc(c, 'sawtooth', f, t, end, src, 8);
    for (i = 0; 2 > i; i++) { var bp = c.createBiquadFilter(), bg = c.createGain(); bp.type = 'bandpass'; bp.frequency.value = fm[i][0]; bp.Q.value = 5; bg.gain.value = fm[i][1]; src.connect(bp); bp.connect(bg); bg.connect(mix); }
    mix.connect(g); g.connect(dst);
  };
  V.timp = function (c, dst, t, d, m, v) {
    var o = c.createOscillator(), g = c.createGain(); o.type = 'sine';
    o.frequency.setValueAtTime(88, t); o.frequency.exponentialRampToValueAtTime(70, t + 0.2);
    g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 1.0); o.connect(g); g.connect(dst); o.start(t); o.stop(t + 1.05);
    var n = c.createGain(), lp = c.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 700;
    n.gain.setValueAtTime(v * 0.4, t); n.gain.exponentialRampToValueAtTime(0.001, t + 0.07); noiseSrc(c, t, 0.09, lp); lp.connect(n); n.connect(dst);
  };
  V.tom = function (c, dst, t, d, m, v) {
    var f = m > 0 ? mtof(m) : 120, o = c.createOscillator(), g = c.createGain(); o.type = 'sine';
    o.frequency.setValueAtTime(f * 1.4, t); o.frequency.exponentialRampToValueAtTime(f * 0.7, t + 0.12);
    g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.35); o.connect(g); g.connect(dst); o.start(t); o.stop(t + 0.4);
  };
  V.rbass = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.frequency.setValueAtTime(1600, t); lp.frequency.exponentialRampToValueAtTime(600, t + 0.12);
    end = adsr(g.gain, t, d, 0.004, 0.08, 0.7, 0.05, v * 0.6);
    osc(c, 'sawtooth', f, t, end, lp); osc(c, 'sine', f, t, end, g); lp.connect(g); g.connect(dst);
  };


  // retro / bouncy voices
  V.rlead = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end, lfo = c.createOscillator(), lg = c.createGain(); lp.type = 'lowpass'; lp.frequency.value = 3800;
    end = adsr(g.gain, t, d, 0.006, 0.08, 0.75, 0.08, v * 0.28);
    var o1 = osc(c, 'square', f, t, end, lp, -7), o2 = osc(c, 'square', f, t, end, lp, 7);
    lfo.frequency.value = 5.5; lg.gain.setValueAtTime(0, t); lg.gain.setValueAtTime(0, t + 0.25); lg.gain.linearRampToValueAtTime(f * 0.005, t + 0.5);
    lfo.connect(lg); lg.connect(o1.frequency); lg.connect(o2.frequency); lfo.start(t); lfo.stop(end + 0.05);
    lp.connect(g); g.connect(dst);
  };
  V.pon = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), lp = c.createBiquadFilter(), end; lp.type = 'lowpass'; lp.frequency.setValueAtTime(3200, t); lp.frequency.exponentialRampToValueAtTime(900, t + 0.12);
    end = adsr(g.gain, t, Math.min(d, 0.12), 0.003, 0.08, 0.2, 0.05, v * 0.35);
    osc(c, 'sawtooth', f, t, end, lp, -6); osc(c, 'sawtooth', f, t, end, lp, 6); lp.connect(g); g.connect(dst);
  };
  V.xylo = function (c, dst, t, d, m, v) {
    var f = mtof(m), g = c.createGain(), g2 = c.createGain();
    g.gain.setValueAtTime(v * 0.5, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.5);
    g2.gain.setValueAtTime(v * 0.25, t); g2.gain.exponentialRampToValueAtTime(0.001, t + 0.12);
    osc(c, 'sine', f, t, t + 0.55, g); osc(c, 'sine', f * 4, t, t + 0.2, g2); g.connect(dst); g2.connect(dst);
  };
  V.pizz = function (c, dst, t, d, m, v) { pluckVoice(c, dst, t, 0.15, m, v * 0.9, 0.55, 0.995, 0.12, 1400); };

  /* ---------- graph ---------- */
  function setupGraph(c, T, vol) {
    var nb = c.createBuffer(1, Math.floor(c.sampleRate * 2), c.sampleRate), nd = nb.getChannelData(0), i;
    for (i = 0; nd.length > i; i++) { nd[i] = Math.random() * 2 - 1; }
    c.nb = nb;
    var sum = c.createGain(), comp = c.createDynamicsCompressor(), master = c.createGain(), shaper = c.createWaveShaper(), an = c.createAnalyser();
    comp.threshold.value = -16; comp.knee.value = 12; comp.ratio.value = 4; comp.attack.value = 0.006; comp.release.value = 0.2;
    var curve = new Float32Array(1024);
    for (i = 0; 1024 > i; i++) { var x = (i / 1023) * 2 - 1; curve[i] = Math.tanh(x * 1.1) / Math.tanh(1.1); }
    shaper.curve = curve;
    master.gain.value = (vol === undefined ? 1 : vol); sum.gain.value = T.gain; an.fftSize = 128; an.smoothingTimeConstant = 0.75;
    var hp = c.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = 28;
    sum.connect(hp); hp.connect(comp); comp.connect(shaper); shaper.connect(master); master.connect(an); an.connect(c.destination);
    // reverb
    var conv = c.createConvolver(), rl = Math.floor(c.sampleRate * 1.8), ib = c.createBuffer(2, rl, c.sampleRate), ch, j;
    for (ch = 0; 2 > ch; ch++) { var id = ib.getChannelData(ch); for (j = 0; rl > j; j++) { id[j] = (Math.random() * 2 - 1) * Math.pow(1 - j / rl, 2.6); } }
    conv.buffer = ib;
    var rvIn = c.createGain(), rvOut = c.createGain(); rvOut.gain.value = 0.7; rvIn.connect(conv); conv.connect(rvOut); rvOut.connect(sum);
    var duck = c.createGain(); duck.gain.value = 1; duck.connect(sum);
    var buses = {};
    function bus(name) {
      if (buses[name]) { return buses[name]; }
      var g = c.createGain(), mx = (MIXD[name] === undefined ? 0.3 : MIXD[name]) * (T.mix[name] === undefined ? 1 : T.mix[name]);
      g.gain.value = mx;
      g.connect(DUCKED[name] ? (T.duck ? duck : sum) : sum);
      var rv = REVD[name];
      if (rv) { var sg = c.createGain(); sg.gain.value = rv; g.connect(sg); sg.connect(rvIn); }
      buses[name] = g; return g;
    }
    return { sum: sum, master: master, an: an, bus: bus, duck: duck };
  }
  function playEv(c, G, T, e, when, spb) {
    var f = V[e.i]; if (!f) { return; }
    if (e.i === 'dkick') { if (T.duck) { G.duck.gain.setValueAtTime(0.3, when); G.duck.gain.linearRampToValueAtTime(1, when + 0.2); } }
    f(c, G.bus(e.i), when, e.d * spb, e.m, e.v);
  }

  /* ---------- public API ---------- */
  var Player = { info: INFO, count: BUILD.length, ctx: null, T: null, G: null, idx: 0, loop: 0, t0: 0, timer: null, playing: false, cur: -1, vol: 0.8, loops: 2, onchange: null };
  Player.build = function (i) { var T = BUILD[i](); T.ev.sort(function (a, b) { return a.t - b.t; }); T.spb = 60 / T.bpm; T.len = T.bars * 4; return T; };
  Player.setGain = function (arr) { Player.gains = arr; };
  function tick() {
    var c = Player.ctx, T = Player.T; if (!c) { return; }
    var now = c.currentTime, guard = 0;
    while (4000 > guard) {
      guard++;
      var e = T.ev[Player.idx], when = Player.t0 + Player.loop * T.len * T.spb + e.t * T.spb;
      if (when > now + 0.45) { break; }
      if (when > now - 0.1) { playEv(c, Player.G, T, e, when, T.spb); }
      Player.idx++;
      if (Player.idx >= T.ev.length) { Player.idx = 0; Player.loop++; if (Player.loop >= (T.loops || Player.loops)) { if (Player.auto) { Player.next(); return; } } }
    }
  }
  Player.play = function (i, frac) {
    Player.stop(true);
    var AC = root.AudioContext || root.webkitAudioContext; if (!AC) { return false; }
    var T = Player.build(i); if (Player.gains) { T.gain = Player.gains[i]; }
    var c = new AC(), G = setupGraph(c, T, 0.0001), k = 0, sb = 0;
    if (frac > 0) { sb = Math.floor(frac * T.len * 4) / 4; while (T.ev.length > k) { if (T.ev[k].t >= sb) { break; } k++; } if (k >= T.ev.length) { k = 0; sb = 0; } }
    Player.ctx = c; Player.T = T; Player.G = G; Player.idx = k; Player.loop = 0; Player.cur = i; Player.t0 = c.currentTime + 0.15 - sb * T.spb; Player.playing = true;
    G.master.gain.setValueAtTime(0.0001, c.currentTime); G.master.gain.linearRampToValueAtTime(Math.max(0.0001, Player.vol), c.currentTime + 2.5);
    c.onstatechange = function () { if (Player.onchange) { Player.onchange(); } };
    Player.timer = setInterval(tick, 50);
    if (Player.onchange) { Player.onchange(); }
    return true;
  };
  Player.running = function () { return !!(Player.ctx && Player.ctx.state === 'running'); };
  Player.resume = function () { if (Player.ctx) { try { Player.ctx.resume(); } catch (e) {} } };
  Player.stop = function (silent) {
    if (Player.timer) { clearInterval(Player.timer); Player.timer = null; }
    if (Player.ctx) { try { Player.ctx.close(); } catch (e) {} Player.ctx = null; }
    Player.playing = false; if (!silent) { Player.cur = -1; if (Player.onchange) { Player.onchange(); } }
  };
  Player.toggle = function () {
    if (!Player.ctx) { Player.play(Player.cur >= 0 ? Player.cur : 0); return; }
    if (Player.playing) { if (Player.ctx.state === 'running') { Player.ctx.suspend(); Player.playing = false; } else { Player.ctx.resume(); } } else { Player.ctx.resume(); Player.playing = true; }
    if (Player.onchange) { Player.onchange(); }
  };
  Player.next = function () { Player.play((Player.cur + 1) % BUILD.length); };
  Player.prev = function () { Player.play((Player.cur + BUILD.length - 1) % BUILD.length); };
  Player.setVol = function (v) { Player.vol = v; if (Player.G) { try { Player.G.master.gain.cancelScheduledValues(Player.ctx.currentTime); Player.G.master.gain.setTargetAtTime(Math.max(0.0001, v), Player.ctx.currentTime, 0.05); } catch (e) { Player.G.master.gain.value = v; } } };
  Player.pos = function () {
    if (!Player.ctx) { return 0; }
    var T = Player.T, p = (Player.ctx.currentTime - Player.t0) / (T.len * T.spb);
    return Math.max(0, p - Math.floor(p));
  };
  Player.levels = function (arr) { if (Player.G) { Player.G.an.getByteFrequencyData(arr); return true; } return false; };
  /* offline render for tests / export */
  Player.render = function (i, seconds, sr) {
    var T = Player.build(i); if (Player.gains) { T.gain = Player.gains[i]; }
    var OC = root.OfflineAudioContext, c = new OC(2, Math.floor(seconds * sr), sr), G = setupGraph(c, T, 1), k, e;
    for (k = 0; T.ev.length > k; k++) { e = T.ev[k]; var when = 0.05 + e.t * T.spb; if (seconds > when) { playEv(c, G, T, e, when, T.spb); } }
    return c.startRendering().then(function (buf) { return { buf: buf, T: T }; });
  };
  Player.gains = [0.32, 0.55, 0.4, 0.4, 0.4, 0.32, 0.36, 0.65];
  root.BGFM = Player;
})(window);
