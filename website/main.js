/* The Navigator — landing page script
   - Dune scene painter (mirrors core_ui dune_scene.dart)
   - Sandstorm sweep (mirrors core_ui sandstorm.dart)
   - First-visit launch curtain (mirrors core_ui launch_curtain.dart)
   - Release manifest + download wiring
   - Procedural Dune soundscape (Web Audio: ambient music + click/whoosh SFX)
*/

(function () {
  'use strict';

  var MANIFEST_URL = 'https://raw.githubusercontent.com/SaiBabooj/The-Navigator/main/update/latest.json';
  var reduceMQ = window.matchMedia ? window.matchMedia('(prefers-reduced-motion: reduce)') : null;
  var prefersReduced = function () { return !!(reduceMQ && reduceMQ.matches); };
  var clamp = function (v, lo, hi) { return Math.min(hi, Math.max(lo, v)); };
  var easeOutCubic = function (t) { return 1 - Math.pow(1 - t, 3); };
  var easeInCubic = function (t) { return t * t * t; };
  var easeOutBack = function (t) { return 1 + 2.70158 * Math.pow(t - 1, 3) + 1.70158 * Math.pow(t - 1, 2); };
  var seg = function (t, a, b, fn) {
    if (t <= a) return 0;
    if (t >= b) return 1;
    return fn((t - a) / (b - a));
  };
  var maxDpr = function () { return Math.min(2, window.devicePixelRatio || 1); };

  function rgba(hex, alpha) {
    var n = parseInt(hex.slice(1), 16);
    return 'rgba(' + ((n >> 16) & 255) + ',' + ((n >> 8) & 255) + ',' + (n & 255) + ',' + alpha + ')';
  }

  /* ======================================================================
     Dune scene painter — dawn (page hero) and dusk (intro curtain)
     ====================================================================== */

  var DUNE = {
    skyDawn: ['#F9E8C2', '#F2D39A', '#E7B46C', '#D9954E'],
    skyDusk: ['#14100D', '#2A1C12', '#8C4720', '#D07A32'],
    layersDawn: [
      { baseline: 0.60, amplitude: 0.060, wavelength: 1.05, speed: 0.30, offset: 0.18, top: '#E0AE68', bottom: '#CF9350', crest: '#F4CF90' },
      { baseline: 0.69, amplitude: 0.075, wavelength: 0.86, speed: 0.48, offset: 0.55, top: '#C98A45', bottom: '#B07134', crest: '#E4B36E' },
      { baseline: 0.80, amplitude: 0.080, wavelength: 0.72, speed: 0.72, offset: 0.84, top: '#9A622F', bottom: '#7E4C22', crest: '#C38A4A' },
      { baseline: 0.92, amplitude: 0.070, wavelength: 0.60, speed: 1.00, offset: 0.32, top: '#573617', bottom: '#3E2711', crest: '#9C6B35' }
    ],
    layersDusk: [
      { baseline: 0.60, amplitude: 0.060, wavelength: 1.05, speed: 0.30, offset: 0.18, top: '#7C4522', bottom: '#5E3319', crest: '#B8703A' },
      { baseline: 0.69, amplitude: 0.075, wavelength: 0.86, speed: 0.48, offset: 0.55, top: '#5E3419', bottom: '#44250F', crest: '#93552B' },
      { baseline: 0.80, amplitude: 0.080, wavelength: 0.72, speed: 0.72, offset: 0.84, top: '#3F220F', bottom: '#2A160A', crest: '#6B3A1B' },
      { baseline: 0.92, amplitude: 0.070, wavelength: 0.60, speed: 1.00, offset: 0.32, top: '#24140A', bottom: '#150C07', crest: '#4A2A13' }
    ]
  };

  function paintStreaks(ctx, w, h, layer, layerIndex, shift, base, amp, streaks, still) {
    var count = Math.round(9 * streaks * (1 + layerIndex * 0.35));
    if (count <= 0) return;
    ctx.lineCap = 'round';
    for (var i = 0; i < count; i++) {
      var seed = (i * 0.618 + layerIndex * 0.271) % 1;
      var travel = still ? seed : (seed + shift * (0.55 + layerIndex * 0.08)) % 1;
      var x = travel * (w + 140) - 70;
      var crestY = h * (base - amp * 0.72);
      var y = crestY - (i % 4) * h * 0.024 - seed * h * 0.03;
      var len = 18 + (i % 5) * 9 + layerIndex * 6;
      var lift = 5 + (i % 3) * 2;
      var alpha = 0.18 + (i % 4) * 0.07;
      ctx.strokeStyle = rgba(layer.crest, alpha);
      ctx.lineWidth = 1.2 + (i % 3) * 0.5;
      ctx.beginPath();
      ctx.moveTo(x, y);
      ctx.quadraticCurveTo(x + len * 0.5, y - lift, x + len, y - lift * 0.35);
      ctx.stroke();
    }
  }

  function paintDuneScene(ctx, w, h, phase, opts) {
    if (w <= 0 || h <= 0) return;
    var dusk = !!opts.dusk;
    var still = !!opts.still;
    var streaks = opts.streaks == null ? 1 : opts.streaks;
    var sunAX = opts.sunX == null ? 0.42 : opts.sunX;
    var sunAY = opts.sunY == null ? -0.12 : opts.sunY;
    var horizon = !!opts.horizon;

    var sky = ctx.createLinearGradient(0, 0, 0, h);
    var skyStops = dusk ? DUNE.skyDusk : DUNE.skyDawn;
    sky.addColorStop(0, skyStops[0]);
    sky.addColorStop(0.42, skyStops[1]);
    sky.addColorStop(0.78, skyStops[2]);
    sky.addColorStop(1, skyStops[3]);
    ctx.fillStyle = sky;
    ctx.fillRect(0, 0, w, h);

    var sunX = w / 2 + sunAX * w / 2;
    var sunY = h / 2 + sunAY * h / 2;
    var glowR = Math.max(w, h) * 0.52;
    var glow = ctx.createRadialGradient(sunX, sunY, 0, sunX, sunY, glowR);
    glow.addColorStop(0, dusk ? 'rgba(255,213,138,0.75)' : 'rgba(255,240,201,0.75)');
    glow.addColorStop(0.42, dusk ? 'rgba(224,138,60,0.38)' : 'rgba(255,213,138,0.38)');
    glow.addColorStop(1, 'rgba(255,213,138,0)');
    ctx.fillStyle = glow;
    ctx.fillRect(0, 0, w, h);

    var pulse = still ? 0 : Math.sin(phase * Math.PI * 2) * h * 0.006;
    var sunScale = opts.sunScale == null ? 1 : opts.sunScale;
    var sunR = Math.min(w, h) * 0.105 * sunScale + pulse;
    var sunCols = dusk ? ['#FFE9B8', '#FFC56E', '#D9792E'] : ['#FFF6DC', '#FFD98F', '#E9A552'];
    var sun = ctx.createRadialGradient(sunX, sunY, 0, sunX, sunY, sunR);
    sun.addColorStop(0, sunCols[0]);
    sun.addColorStop(0.62, sunCols[1]);
    sun.addColorStop(1, sunCols[2]);
    ctx.fillStyle = sun;
    ctx.beginPath();
    ctx.arc(sunX, sunY, sunR, 0, Math.PI * 2);
    ctx.fill();

    var layers = dusk ? DUNE.layersDusk : DUNE.layersDawn;
    for (var li = 0; li < layers.length; li++) {
      var L = layers[li];
      // Hero pushes the ridges into the lower quarter of the viewport so copy sits on sky.
      var base = horizon ? 0.80 + (L.baseline - 0.60) * 0.52 : L.baseline;
      var amp = L.amplitude * (horizon ? 0.9 : 1);
      var shift = still ? L.offset : (L.offset + phase * L.speed);
      var wavelength = w * L.wavelength;
      var steps = 36;

      var crestPath = new Path2D();
      for (var s = 0; s <= steps; s++) {
        var x = (w * s) / steps;
        var t = (x / wavelength) * Math.PI * 2 + shift * Math.PI * 2;
        var y = h * (base - amp * (0.62 * Math.sin(t) + 0.38 * Math.sin(t * 0.52 + 1.25)));
        if (s === 0) crestPath.moveTo(x, y);
        else crestPath.lineTo(x, y);
      }
      var fill = new Path2D(crestPath);
      fill.lineTo(w, h);
      fill.lineTo(0, h);
      fill.closePath();
      var grad = ctx.createLinearGradient(0, h * (base - amp), 0, h);
      grad.addColorStop(0, L.top);
      grad.addColorStop(1, L.bottom);
      ctx.fillStyle = grad;
      ctx.fill(fill);

      ctx.strokeStyle = rgba(L.crest, 0.65);
      ctx.lineWidth = 1.4;
      ctx.stroke(crestPath);

      paintStreaks(ctx, w, h, L, li, shift, base, amp, streaks, still);
    }

    if (!still) {
      for (var i = 0; i < 16; i++) {
        var seed = (i * 0.377) % 1;
        var mx = ((seed + phase * (0.2 + seed * 0.15)) % 1) * w;
        var my = h * (0.3 + ((i * 0.191) % 0.55)) + Math.sin(phase * Math.PI * 2 + i) * 6;
        ctx.fillStyle = 'rgba(255,240,201,0.35)';
        ctx.beginPath();
        ctx.arc(mx, my, 1.1 + (i % 3) * 0.5, 0, Math.PI * 2);
        ctx.fill();
      }
    }
  }

  /* ======================================================================
     Hero dune scene
     ====================================================================== */

  function initHeroScene() {
    var heroEl = document.querySelector('.hero');
    var canvas = document.getElementById('duneScene');
    if (!heroEl || !canvas) return;
    var ctx = canvas.getContext('2d', { alpha: false });
    var state = { w: 0, h: 0, dpr: 1, running: false, raf: 0, phase: 0, start: 0, visible: true };

    function size() {
      var r = canvas.getBoundingClientRect();
      state.dpr = maxDpr();
      state.w = Math.max(1, r.width);
      state.h = Math.max(1, r.height);
      canvas.width = Math.round(state.w * state.dpr);
      canvas.height = Math.round(state.h * state.dpr);
      ctx.setTransform(state.dpr, 0, 0, state.dpr, 0, 0);
    }

    function draw(phase, still) {
      paintDuneScene(ctx, state.w, state.h, phase, {
        dusk: false, sunX: 0.5, sunY: -0.4, sunScale: 0.9, streaks: 1, still: still, horizon: true
      });
    }

    function frame(now) {
      if (!state.running) return;
      var period = 18000;
      state.phase = ((now - state.start) % period) / period;
      draw(state.phase, false);
      state.raf = requestAnimationFrame(frame);
    }

    function start() {
      if (state.running || prefersReduced() || !state.visible || document.hidden) return;
      state.running = true;
      state.start = performance.now() - state.phase * 18000;
      state.raf = requestAnimationFrame(frame);
    }

    function stop() {
      state.running = false;
      cancelAnimationFrame(state.raf);
    }

    function refresh() {
      if (prefersReduced()) {
        stop();
        draw(0, true);
      } else if (state.visible && !document.hidden) {
        start();
      }
    }

    size();
    if (prefersReduced()) draw(0, true);
    else start();

    var resizeRaf = 0;
    function onResize() {
      cancelAnimationFrame(resizeRaf);
      resizeRaf = requestAnimationFrame(function () {
        size();
        if (!state.running) draw(prefersReduced() ? 0 : state.phase, prefersReduced());
      });
    }
    if ('ResizeObserver' in window) new ResizeObserver(onResize).observe(heroEl);
    window.addEventListener('resize', onResize);

    if ('IntersectionObserver' in window) {
      new IntersectionObserver(function (entries) {
        state.visible = entries[0].isIntersecting;
        refresh();
      }, { threshold: 0.01 }).observe(heroEl);
    }

    document.addEventListener('visibilitychange', refresh);
    if (reduceMQ && reduceMQ.addEventListener) {
      reduceMQ.addEventListener('change', function () {
        if (prefersReduced()) { stop(); draw(0, true); }
        else refresh();
      });
    }
  }

  /* ======================================================================
     Sandstorm sweep
     ====================================================================== */

  var STORM_MS = 950;
  var storm = { canvas: null, ctx: null, raf: 0, w: 0, h: 0, dpr: 1 };

  function paintSandstorm(ctx, w, h, p) {
    ctx.clearRect(0, 0, w, h);
    if (p <= 0 || p >= 1) return;
    var ease = p * p * (3 - 2 * p);
    var env = clamp(Math.sin(Math.PI * p), 0, 1);
    var front = w * (-0.2 + 1.42 * ease);

    ctx.fillStyle = 'rgba(233,198,142,' + 0.24 * env + ')';
    ctx.fillRect(0, 0, w, h);

    for (var i = 0; i < 5; i++) {
      var seed = (i * 0.37 + 0.11) % 1;
      var cx = front + (seed - 0.5) * w * 0.42;
      var cy = h * (0.18 + ((i * 0.53) % 0.68));
      var radius = h * (0.26 + (i % 3) * 0.07);
      var g = ctx.createRadialGradient(cx, cy, 0, cx, cy, radius);
      g.addColorStop(0, 'rgba(233,198,142,' + 0.5 * env + ')');
      g.addColorStop(0.55, 'rgba(194,90,36,' + 0.26 * env + ')');
      g.addColorStop(1, 'rgba(194,90,36,0)');
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.arc(cx, cy, radius, 0, Math.PI * 2);
      ctx.fill();
    }

    ctx.lineCap = 'round';
    for (var s = 0; s < 34; s++) {
      var s1 = (s * 0.618) % 1;
      var s2 = (s * 0.371 + 0.17) % 1;
      var x = front + (s1 - 0.35) * w * 0.85;
      var y = h * s2;
      var len = 46 + (s % 5) * 26;
      var lift = 8 + (s % 4) * 4;
      var col = s % 2 === 0 ? '247,234,203' : '233,198,142';
      ctx.strokeStyle = 'rgba(' + col + ',' + (0.28 + (s % 3) * 0.1) * env + ')';
      ctx.lineWidth = 1.1 + (s % 3) * 0.6;
      ctx.beginPath();
      ctx.moveTo(x - len, y + lift);
      ctx.quadraticCurveTo(x - len * 0.45, y + lift * 0.2, x, y);
      ctx.stroke();
    }

    for (var k = 0; k < 70; k++) {
      var g1 = (k * 0.412 + 0.07) % 1;
      var g2 = (k * 0.213 + 0.23) % 1;
      var gx = front + (g1 - 0.4) * w * 0.72;
      var gy = h * g2;
      ctx.fillStyle = 'rgba(255,213,138,' + (0.3 + (k % 4) * 0.08) * env + ')';
      ctx.beginPath();
      ctx.arc(gx, gy, 1.0 + (k % 3) * 0.6, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  function sizeStorm() {
    storm.dpr = maxDpr();
    storm.w = window.innerWidth;
    storm.h = window.innerHeight;
    storm.canvas.width = Math.round(storm.w * storm.dpr);
    storm.canvas.height = Math.round(storm.h * storm.dpr);
    storm.ctx.setTransform(storm.dpr, 0, 0, storm.dpr, 0, 0);
  }

  function playSandstorm() {
    if (prefersReduced() || !storm.canvas) return;
    DuneAudio.whoosh();
    cancelAnimationFrame(storm.raf);
    sizeStorm();
    storm.canvas.classList.add('is-active');
    var start = performance.now();
    function frame(now) {
      var p = clamp((now - start) / STORM_MS, 0, 1);
      paintSandstorm(storm.ctx, storm.w, storm.h, p);
      if (p < 1) {
        storm.raf = requestAnimationFrame(frame);
      } else {
        storm.canvas.classList.remove('is-active');
        storm.ctx.clearRect(0, 0, storm.w, storm.h);
      }
    }
    storm.raf = requestAnimationFrame(frame);
  }

  function initSandstorm() {
    storm.canvas = document.getElementById('sandstorm');
    if (!storm.canvas) return;
    storm.ctx = storm.canvas.getContext('2d');
    window.addEventListener('resize', function () {
      if (storm.canvas.classList.contains('is-active')) {
        sizeStorm();
      }
    });
  }

  /* ======================================================================
     Release manifest + download wiring
     ====================================================================== */

  function formatDate(iso) {
    if (typeof iso !== 'string' || !iso) return '';
    var d = new Date(iso.length <= 10 ? iso + 'T00:00:00Z' : iso);
    if (isNaN(d.getTime())) return '';
    try {
      return new Intl.DateTimeFormat('en-GB', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC' })
        .format(d).toUpperCase();
    } catch (e) {
      return '';
    }
  }

  var statusTimer = 0;
  function setManifestStatus(text, sticky) {
    var el = document.getElementById('manifestStatus');
    if (!el) return;
    clearTimeout(statusTimer);
    el.textContent = text || '';
    if (text && !sticky) {
      statusTimer = setTimeout(function () { el.textContent = ''; }, 5000);
    }
  }

  function applyManifest(data) {
    var name = String(data.versionName).replace(/^v/i, '').trim();
    if (!name) return;
    document.querySelectorAll('.js-version').forEach(function (el) { el.textContent = 'v' + name; });
    document.querySelectorAll('.js-version-full').forEach(function (el) { el.textContent = 'IN v' + name; });
    if (typeof data.versionCode === 'number' && data.versionCode > 0) {
      document.querySelectorAll('.js-build').forEach(function (el) { el.textContent = 'BUILD ' + data.versionCode; });
    }
    if (typeof data.notes === 'string' && data.notes.trim()) {
      document.querySelectorAll('.js-notes').forEach(function (el) { el.textContent = data.notes.trim(); });
    }
    var date = formatDate(data.publishedAt);
    if (date) {
      document.querySelectorAll('.js-published').forEach(function (el) { el.textContent = date; });
    }
  }

  function loadManifest(manual) {
    var controller = typeof AbortController !== 'undefined' ? new AbortController() : null;
    var timer = setTimeout(function () { if (controller) controller.abort(); }, 6000);
    var opts = { cache: 'no-store', headers: { Accept: 'application/json' } };
    if (controller) opts.signal = controller.signal;

    return fetch(MANIFEST_URL, opts)
      .then(function (res) {
        if (!res.ok) throw new Error('HTTP ' + res.status);
        return res.json();
      })
      .then(function (data) {
        if (!data || typeof data.versionName !== 'string' || typeof data.versionCode !== 'number' || typeof data.notes !== 'string') {
          throw new Error('Unexpected manifest shape');
        }
        applyManifest(data);
        if (manual) setManifestStatus('CHARTS REFRESHED · v' + String(data.versionName).replace(/^v/i, ''));
      })
      .catch(function () {
        // Fail silently on load; keep the static fallback copy on the page.
        if (manual) setManifestStatus('COULDN\u2019T REACH THE CHARTS \u2014 SHOWING THE LAST KNOWN EDITION.');
      })
      .then(function () { clearTimeout(timer); });
  }

  function initDownload() {
    document.querySelectorAll('.js-download').forEach(function (link) {
      link.addEventListener('click', function () {
        DuneAudio.cta();
        playSandstorm();
        link.classList.remove('is-launching');
        // Force reflow so the glow can replay on rapid clicks.
        void link.offsetWidth;
        link.classList.add('is-launching');
        setTimeout(function () { link.classList.remove('is-launching'); }, 1200);
      });
    });

    var brand = document.getElementById('brandLink');
    if (brand) {
      brand.addEventListener('click', function () { playSandstorm(); });
    }

    var refreshBtn = document.getElementById('refreshBtn');
    if (refreshBtn) {
      refreshBtn.addEventListener('click', function () {
        DuneAudio.cta();
        playSandstorm();
        refreshBtn.classList.add('is-spinning');
        setManifestStatus('READING THE LATEST CHARTS\u2026', true);
        loadManifest(true).then(function () {
          refreshBtn.classList.remove('is-spinning');
          setManifestStatus(document.getElementById('manifestStatus').textContent, false);
        });
      });
    }

    loadManifest(false);
  }

  /* ======================================================================
     Pull-to-refresh → sandstorm
     ====================================================================== */

  function initPullRefresh() {
    var hint = document.getElementById('pullHint');
    var hintText = document.getElementById('pullHintText');
    var introEl = document.getElementById('intro');
    if (!hint || !hintText) return;
    var THRESHOLD = 68;
    var startY = null;
    var pullDist = 0;
    var pulling = false;
    var armed = false;

    function isBlocked() {
      return !!(introEl && !introEl.hidden);
    }

    function reset() {
      pulling = false;
      startY = null;
      pullDist = 0;
      armed = false;
      hint.classList.remove('is-active');
      hint.style.setProperty('--pull', '0');
      hintText.textContent = 'PULL TO RAISE A SANDSTORM';
    }

    window.addEventListener('touchstart', function (e) {
      if (e.touches.length !== 1 || isBlocked()) return;
      if (window.scrollY <= 0) {
        startY = e.touches[0].clientY;
        pulling = true;
        pullDist = 0;
      }
    }, { passive: true });

    window.addEventListener('touchmove', function (e) {
      if (!pulling || startY === null) return;
      if (window.scrollY > 0) { reset(); return; }
      var dy = e.touches[0].clientY - startY;
      if (dy <= 0) { reset(); return; }
      pullDist = Math.min(dy * 0.55, 110);
      var progress = pullDist / THRESHOLD;
      if (pullDist >= THRESHOLD && !armed) {
        armed = true;
        DuneAudio.chime();
      } else if (pullDist < THRESHOLD) {
        armed = false;
      }
      hint.classList.add('is-active');
      hint.style.setProperty('--pull', String(clamp(progress, 0, 1.4)));
      hintText.textContent = pullDist >= THRESHOLD ? 'RELEASE THE SANDSTORM' : 'PULL TO RAISE A SANDSTORM';
    }, { passive: true });

    function endTouch() {
      if (!pulling) return;
      var fire = pullDist >= THRESHOLD;
      reset();
      if (fire) {
        playSandstorm();
        loadManifest(true);
      }
    }

    window.addEventListener('touchend', endTouch, { passive: true });
    window.addEventListener('touchcancel', reset, { passive: true });
  }

  /* ======================================================================
     First-visit launch curtain
     ====================================================================== */

  function initIntro() {
    var intro = document.getElementById('intro');
    if (!intro) return;

    var scene = document.getElementById('introScene');
    var emblem = document.getElementById('introEmblem');
    var title = document.getElementById('introTitle');
    var tag = document.getElementById('introTag');
    var rule = document.getElementById('introRule');
    var hint = document.getElementById('introHint');
    if (!scene || !emblem || !title || !tag || !rule || !hint) return;

    var sctx = scene.getContext('2d');
    var TOTAL = 2600;
    var SKIP_MS = 160;
    var MAX_TICK = 100;
    var active = false;
    var raf = 0;
    var last = null;
    var elapsed = 0;
    var progress = 0;
    var skipAt = null;
    var skipFrom = 0;
    var sw = 0, sh = 0;

    function sizeScene() {
      var dpr = maxDpr();
      var r = scene.getBoundingClientRect();
      sw = Math.max(1, r.width);
      sh = Math.max(1, r.height);
      scene.width = Math.round(sw * dpr);
      scene.height = Math.round(sh * dpr);
      sctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    }

    function render(p) {
      var appear = seg(p, 0.0, 0.55, easeOutCubic);
      var emblemIn = seg(p, 0.0, 0.58, easeOutBack);
      var titleIn = seg(p, 0.12, 0.52, easeOutCubic);
      var tagIn = seg(p, 0.30, 0.68, easeOutCubic);
      var hintIn = seg(p, 0.55, 0.82, easeOutCubic);
      var exit = seg(p, 0.86, 1.0, easeInCubic);

      intro.style.opacity = String(1 - exit);
      intro.style.transform = 'scale(' + (1 + 0.05 * exit) + ')';

      paintDuneScene(sctx, sw, sh, appear * 2.2, {
        dusk: true, sunX: 0, sunY: 0.42, streaks: 1.5, still: false, horizon: false
      });

      var eo = clamp(emblemIn, 0, 1);
      emblem.style.opacity = String(eo);
      emblem.style.transform = 'rotate(' + (-0.65 * (1 - emblemIn)) + 'rad) scale(' + (0.72 + 0.28 * emblemIn) + ')';

      title.style.opacity = String(titleIn);
      title.style.transform = 'translateY(' + (18 * (1 - titleIn)) + 'px)';
      title.style.letterSpacing = (3 + 4 * titleIn) + 'px';

      tag.style.opacity = String(tagIn);

      var rw = Math.min(window.innerWidth * 0.32, 320) * (0.4 + 0.6 * tagIn);
      rule.style.width = rw + 'px';
      rule.style.opacity = String(tagIn * 0.8);

      hint.style.opacity = String(hintIn * 0.55);
    }

    function cleanup() {
      active = false;
      cancelAnimationFrame(raf);
      intro.removeEventListener('pointerdown', requestSkip);
      window.removeEventListener('keydown', requestSkip);
      window.removeEventListener('wheel', requestSkip);
      window.removeEventListener('resize', onResize);
      intro.hidden = true;
      intro.style.opacity = '';
      intro.style.transform = '';
    }

    function frame(now) {
      if (!active) return;
      if (last === null) last = now;
      var delta = clamp(now - last, 0, MAX_TICK);
      last = now;
      elapsed += delta;

      var next;
      if (skipAt !== null) {
        next = clamp(skipFrom + (elapsed - skipAt) / SKIP_MS, 0, 1);
      } else {
        next = clamp(elapsed / TOTAL, 0, 1);
      }
      progress = next;
      render(next);

      if (next >= 1) {
        cleanup();
        return;
      }
      raf = requestAnimationFrame(frame);
    }

    function requestSkip() {
      if (!active || skipAt !== null || progress >= 1) return;
      skipAt = elapsed;
      skipFrom = progress;
    }

    function onResize() {
      if (active) sizeScene();
    }

    function begin() {
      active = true;
      intro.hidden = false;
      sizeScene();
      render(0);

      intro.addEventListener('pointerdown', requestSkip);
      window.addEventListener('keydown', requestSkip);
      window.addEventListener('wheel', requestSkip, { passive: true });
      window.addEventListener('resize', onResize);

      raf = requestAnimationFrame(frame);
    }

    // Only first visit, never for reduced motion, never when deep-linked.
    if (prefersReduced() || (location.hash && location.hash !== '#top')) return;
    try {
      if (sessionStorage.getItem('nav_intro_seen')) return;
      sessionStorage.setItem('nav_intro_seen', '1');
    } catch (e) {
      return;
    }
    begin();
  }

  /* ======================================================================
     Dune soundscape — procedural ambient music + UI sounds (Web Audio only,
     no audio files). Evolving desert score: low D drone, drifting wind, slow
     phrygian pad swells, ney-style lead phrases, tribal frame-drum groove
     that swells in and recedes, oud-like pluck runs and a soft sub pulse.
     ====================================================================== */

  var DuneAudio = (function () {
    var AC = window.AudioContext || window.webkitAudioContext;
    var ctx = null;
    var master = null;
    var ambientGain = null;
    var sfxGain = null;
    var noiseBuf = null;
    var echo = null;
    var drumBus = null;
    var muted = false;
    var ambientStarted = false;
    var padTimer = 0;
    var bellTimer = 0;
    var subTimer = 0;
    var leadTimer = 0;
    var drumTimer = 0;
    var padIndex = 0;
    var leadIndex = 0;
    var drumCycle = 0;
    var lastLeadFreq = 0;

    try { muted = localStorage.getItem('nav_sound') === 'off'; } catch (e) {}

    // D phrygian colour: D A D A → D A Eb F → C G C Eb → A E C E
    var CHORDS = [
      [146.83, 220.00, 293.66, 440.00],
      [146.83, 220.00, 311.13, 349.23],
      [130.81, 196.00, 261.63, 311.13],
      [110.00, 164.81, 261.63, 329.63]
    ];
    var SCALE = [293.66, 311.13, 349.23, 392.00, 440.00, 523.25, 587.33];
    // Lead scale adds Bb: D Eb F G A Bb C D
    var LEAD_SCALE = [293.66, 311.13, 349.23, 392.00, 440.00, 466.16, 523.25, 587.33];
    // [scale degree, beats] motifs, cycled with variation
    var MOTIFS = [
      [[4, 1.5], [3, 0.75], [2, 1.5], [1, 0.75], [0, 2.6]],
      [[0, 1], [1, 0.5], [2, 1.5], [4, 1.5], [3, 0.75], [2, 2.2]],
      [[2, 1.2], [4, 1.6], [5, 0.8], [4, 0.8], [3, 1.1], [2, 2.4]],
      [[4, 1.2], [5, 0.6], [4, 0.9], [2, 1.2], [1, 0.8], [0, 2.6]],
      [[3, 0.9], [4, 1.4], [6, 1.6], [5, 0.8], [4, 1.2], [3, 2.2]]
    ];
    var BEAT = 60 / 62;
    var DRUM_BAR = BEAT * 16;
    // Slow 2-bar tribal groove: [beat offset, velocity]
    var DRUM_LOW = [
      [0, 1], [0.75, 0.55], [3, 0.9], [4, 0.75], [4.75, 0.5], [6.5, 0.65],
      [8, 1], [8.75, 0.55], [10.5, 0.85], [12, 0.8], [12.75, 0.5], [14, 0.7]
    ];
    var DRUM_RIM = [
      [1.5, 0.5], [2.5, 0.35], [5.5, 0.45], [7.25, 0.3],
      [9.5, 0.5], [11, 0.4], [13.25, 0.45], [15.25, 0.35]
    ];

    function panConnect(node, dest, amount) {
      if (ctx.createStereoPanner) {
        var p = ctx.createStereoPanner();
        p.pan.value = amount || 0;
        node.connect(p);
        p.connect(dest);
      } else {
        node.connect(dest);
      }
    }

    function makeNoise(seconds) {
      var len = Math.floor(ctx.sampleRate * seconds);
      var buf = ctx.createBuffer(1, len, ctx.sampleRate);
      var data = buf.getChannelData(0);
      var last = 0;
      for (var i = 0; i < len; i++) {
        last = (last + 0.02 * (Math.random() * 2 - 1)) / 1.02;
        data[i] = last * 3.2;
      }
      return buf;
    }

    function buildAmbient() {
      // Desert wind: brown noise through a slowly wandering band-pass.
      var wind = ctx.createBufferSource();
      wind.buffer = noiseBuf;
      wind.loop = true;
      var windFilter = ctx.createBiquadFilter();
      windFilter.type = 'bandpass';
      windFilter.frequency.value = 420;
      windFilter.Q.value = 0.7;
      var windGain = ctx.createGain();
      windGain.gain.value = 0.05;
      wind.connect(windFilter);
      windFilter.connect(windGain);
      windGain.connect(ambientGain);
      var windLfo = ctx.createOscillator();
      windLfo.frequency.value = 0.06;
      var windLfoGain = ctx.createGain();
      windLfoGain.gain.value = 210;
      windLfo.connect(windLfoGain);
      windLfoGain.connect(windFilter.frequency);
      var windLfo2 = ctx.createOscillator();
      windLfo2.frequency.value = 0.09;
      var windLfo2Gain = ctx.createGain();
      windLfo2Gain.gain.value = 0.02;
      windLfo2.connect(windLfo2Gain);
      windLfo2Gain.connect(windGain.gain);

      // Low D drone with a breathing low-pass.
      var droneFilter = ctx.createBiquadFilter();
      droneFilter.type = 'lowpass';
      droneFilter.frequency.value = 175;
      droneFilter.Q.value = 0.8;
      var droneGain = ctx.createGain();
      droneGain.gain.value = 0.055;
      droneFilter.connect(droneGain);
      droneGain.connect(ambientGain);
      [73.42, 73.42, 110.0].forEach(function (freq, i) {
        var osc = ctx.createOscillator();
        osc.type = i === 2 ? 'sine' : 'sawtooth';
        osc.frequency.value = freq;
        osc.detune.value = i === 0 ? -6 : (i === 1 ? 6 : 0);
        osc.connect(droneFilter);
        osc.start();
      });
      var droneLfo = ctx.createOscillator();
      droneLfo.frequency.value = 0.045;
      var droneLfoGain = ctx.createGain();
      droneLfoGain.gain.value = 70;
      droneLfo.connect(droneLfoGain);
      droneLfoGain.connect(droneFilter.frequency);

      // Shared echo for the distant plucks.
      echo = ctx.createDelay(1.0);
      echo.delayTime.value = 0.42;
      var feedback = ctx.createGain();
      feedback.gain.value = 0.36;
      var wet = ctx.createGain();
      wet.gain.value = 0.35;
      echo.connect(feedback);
      feedback.connect(echo);
      echo.connect(wet);
      wet.connect(ambientGain);

      // Drum bus: the groove fades in and out across cycles.
      drumBus = ctx.createGain();
      drumBus.gain.value = 0.0001;
      drumBus.connect(ambientGain);

      wind.start();
      windLfo.start();
      windLfo2.start();
      droneLfo.start();
    }

    function padSwell(freq, t0, dur, vol, pan) {
      var lp = ctx.createBiquadFilter();
      lp.type = 'lowpass';
      lp.frequency.value = 820;
      lp.Q.value = 0.4;
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t0);
      g.gain.linearRampToValueAtTime(vol, t0 + 3.8);
      g.gain.setValueAtTime(vol, t0 + dur - 4.5);
      g.gain.linearRampToValueAtTime(0.0001, t0 + dur);
      lp.connect(g);
      panConnect(g, ambientGain, pan);
      var o1 = ctx.createOscillator();
      o1.type = 'triangle';
      o1.frequency.value = freq;
      o1.detune.value = -4;
      var o2 = ctx.createOscillator();
      o2.type = 'sine';
      o2.frequency.value = freq;
      o2.detune.value = 5;
      o1.connect(lp);
      o2.connect(lp);
      o1.start(t0);
      o2.start(t0);
      o1.stop(t0 + dur + 0.1);
      o2.stop(t0 + dur + 0.1);
    }

    function pluck(freq, t0, vol, pan) {
      var lp = ctx.createBiquadFilter();
      lp.type = 'lowpass';
      lp.frequency.setValueAtTime(2400, t0);
      lp.frequency.exponentialRampToValueAtTime(420, t0 + 1.8);
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t0);
      g.gain.linearRampToValueAtTime(vol, t0 + 0.012);
      g.gain.exponentialRampToValueAtTime(0.0001, t0 + 3.2);
      lp.connect(g);
      panConnect(g, ambientGain, pan);
      g.connect(echo);
      var o1 = ctx.createOscillator();
      o1.type = 'triangle';
      o1.frequency.value = freq;
      var o2 = ctx.createOscillator();
      o2.type = 'sine';
      o2.frequency.value = freq * 2;
      var o2g = ctx.createGain();
      o2g.gain.value = 0.28;
      o1.connect(lp);
      o2.connect(o2g);
      o2g.connect(lp);
      o1.start(t0);
      o2.start(t0);
      o1.stop(t0 + 3.4);
      o2.stop(t0 + 3.4);
    }

    function leadNote(freq, t0, dur, vol, pan) {
      var lp = ctx.createBiquadFilter();
      lp.type = 'lowpass';
      lp.frequency.value = 1450;
      lp.Q.value = 0.5;
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t0);
      g.gain.linearRampToValueAtTime(vol, t0 + Math.min(0.3, dur * 0.4));
      g.gain.setValueAtTime(vol, t0 + Math.max(0.32, dur - 0.22));
      g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur + 0.4);
      lp.connect(g);
      panConnect(g, ambientGain, pan);
      var o1 = ctx.createOscillator();
      o1.type = 'sine';
      var o2 = ctx.createOscillator();
      o2.type = 'triangle';
      var o2g = ctx.createGain();
      o2g.gain.value = 0.24;
      // Legato glide from the previous note, like a ney player slurring.
      var from = lastLeadFreq > 0 ? lastLeadFreq : freq;
      o1.frequency.setValueAtTime(from, t0);
      o1.frequency.exponentialRampToValueAtTime(freq, t0 + 0.11);
      o2.frequency.setValueAtTime(from, t0);
      o2.frequency.exponentialRampToValueAtTime(freq, t0 + 0.11);
      lastLeadFreq = freq;
      var vib = ctx.createOscillator();
      vib.frequency.value = 5.1;
      var vibGain = ctx.createGain();
      vibGain.gain.setValueAtTime(0, t0);
      vibGain.gain.linearRampToValueAtTime(freq * 0.0055, t0 + dur * 0.8);
      vib.connect(vibGain);
      vibGain.connect(o1.frequency);
      vibGain.connect(o2.frequency);
      o1.connect(lp);
      o2.connect(o2g);
      o2g.connect(lp);
      var end = t0 + dur + 0.5;
      o1.start(t0);
      o2.start(t0);
      vib.start(t0);
      o1.stop(end);
      o2.stop(end);
      vib.stop(end);
    }

    function scheduleLead() {
      if (!ctx || muted || document.hidden) return;
      var motif = MOTIFS[leadIndex % MOTIFS.length];
      leadIndex++;
      var t = ctx.currentTime + 0.35;
      var pan = leadIndex % 2 ? 0.22 : -0.22;
      // Soft breath before the phrase for the flute feel.
      var n = ctx.createBufferSource();
      n.buffer = noiseBuf;
      var bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.frequency.value = 1100;
      bp.Q.value = 0.7;
      var ng = ctx.createGain();
      ng.gain.setValueAtTime(0.0001, t);
      ng.gain.linearRampToValueAtTime(0.022, t + 0.25);
      ng.gain.exponentialRampToValueAtTime(0.0001, t + 0.75);
      n.connect(bp);
      bp.connect(ng);
      panConnect(ng, ambientGain, pan * 0.5);
      n.start(t, Math.random() * 1.2, 0.85);
      motif.forEach(function (step) {
        var dur = step[1] * BEAT * 0.92;
        leadNote(LEAD_SCALE[step[0]], t, dur, 0.06, pan);
        t += dur + 0.06;
      });
    }

    function lowDrum(t0, vel) {
      var o = ctx.createOscillator();
      o.type = 'sine';
      o.frequency.setValueAtTime(96, t0);
      o.frequency.exponentialRampToValueAtTime(44, t0 + 0.2);
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t0);
      g.gain.linearRampToValueAtTime(0.12 * vel, t0 + 0.012);
      g.gain.exponentialRampToValueAtTime(0.0001, t0 + 0.55);
      o.connect(g);
      g.connect(drumBus);
      o.start(t0);
      o.stop(t0 + 0.6);
      var n = ctx.createBufferSource();
      n.buffer = noiseBuf;
      var lp = ctx.createBiquadFilter();
      lp.type = 'lowpass';
      lp.frequency.value = 160;
      var ng = ctx.createGain();
      ng.gain.setValueAtTime(0.055 * vel, t0);
      ng.gain.exponentialRampToValueAtTime(0.0001, t0 + 0.2);
      n.connect(lp);
      lp.connect(ng);
      ng.connect(drumBus);
      n.start(t0, Math.random() * 1.5, 0.25);
    }

    function rim(t0, vel) {
      var n = ctx.createBufferSource();
      n.buffer = noiseBuf;
      var bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.frequency.value = 880 + Math.random() * 320;
      bp.Q.value = 2.4;
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t0);
      g.gain.linearRampToValueAtTime(0.05 * vel, t0 + 0.004);
      g.gain.exponentialRampToValueAtTime(0.0001, t0 + 0.1);
      n.connect(bp);
      bp.connect(g);
      g.connect(drumBus);
      n.start(t0, Math.random() * 1.5, 0.14);
    }

    // 4-cycle arrangement: 1 quiet cycle (pads/lead), 3 groove cycles,
    // with an accelerating rim fill on the third.
    function scheduleDrumCycle() {
      if (!ctx) return;
      var active = drumCycle % 4 !== 0 && !muted && !document.hidden;
      var t0 = ctx.currentTime + 0.08;
      if (drumBus) {
        drumBus.gain.cancelScheduledValues(t0);
        drumBus.gain.setTargetAtTime(active ? 0.95 : 0.0001, t0, active ? 1.2 : 0.6);
      }
      if (active) {
        DRUM_LOW.forEach(function (hit) { lowDrum(t0 + hit[0] * BEAT, hit[1]); });
        DRUM_RIM.forEach(function (hit) { rim(t0 + hit[0] * BEAT, hit[1]); });
        if (drumCycle % 4 === 2) {
          [[15, 0.3], [15.25, 0.4], [15.5, 0.55], [15.75, 0.7]].forEach(function (hit) {
            rim(t0 + hit[0] * BEAT, hit[1]);
          });
        }
      }
      drumCycle++;
      drumTimer = setTimeout(scheduleDrumCycle, DRUM_BAR * 1000);
    }

    function schedulePad() {
      if (!ctx || muted || document.hidden) return;
      var chord = CHORDS[padIndex % CHORDS.length];
      padIndex++;
      var t0 = ctx.currentTime + 0.25;
      var spread = [-0.28, 0.22, 0.32, -0.2];
      chord.forEach(function (freq, i) { padSwell(freq, t0 + i * 0.35, 14, 0.028, spread[i] || 0); });
    }

    function scheduleBell() {
      if (!ctx || muted || document.hidden) return;
      var t0 = ctx.currentTime + 0.3;
      // Now and then a short oud-like arpeggio run instead of a single bell.
      if (Math.random() < 0.22) {
        var run = Math.random() < 0.5 ? [2, 4, 5, 6] : [6, 5, 4, 2];
        run.forEach(function (deg, i) {
          pluck(SCALE[deg], t0 + i * 0.28, 0.036, -0.3 + i * 0.2);
        });
        return;
      }
      pluck(SCALE[Math.floor(Math.random() * SCALE.length)], t0, 0.055, Math.random() * 0.7 - 0.35);
      if (Math.random() < 0.35) {
        pluck(SCALE[Math.floor(Math.random() * SCALE.length)], t0 + 0.55, 0.04, Math.random() * 0.7 - 0.35);
      }
    }

    function scheduleSub() {
      if (!ctx || muted || document.hidden) return;
      var t0 = ctx.currentTime + 0.2;
      var osc = ctx.createOscillator();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(52, t0);
      osc.frequency.exponentialRampToValueAtTime(38, t0 + 2.4);
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t0);
      g.gain.linearRampToValueAtTime(0.085, t0 + 1.1);
      g.gain.exponentialRampToValueAtTime(0.0001, t0 + 3.2);
      osc.connect(g);
      g.connect(ambientGain);
      osc.start(t0);
      osc.stop(t0 + 3.4);
    }

    function loopPad() { schedulePad(); padTimer = setTimeout(loopPad, 11000); }
    function loopBell() { scheduleBell(); bellTimer = setTimeout(loopBell, 7500 + Math.random() * 7500); }
    function loopSub() { scheduleSub(); subTimer = setTimeout(loopSub, 9000 + Math.random() * 4000); }
    function loopLead() { scheduleLead(); leadTimer = setTimeout(loopLead, 14000 + Math.random() * 7000); }

    function startAmbient() {
      if (ambientStarted || !ctx) return;
      ambientStarted = true;
      schedulePad();
      padTimer = setTimeout(loopPad, 11000);
      bellTimer = setTimeout(loopBell, 2600);
      subTimer = setTimeout(loopSub, 1200);
      leadTimer = setTimeout(loopLead, 6500);
      scheduleDrumCycle();
    }

    function init() {
      if (ctx || !AC) return;
      try { ctx = new AC(); } catch (e) { ctx = null; return; }
      var comp = ctx.createDynamicsCompressor();
      comp.threshold.value = -18;
      comp.knee.value = 20;
      comp.ratio.value = 4;
      comp.attack.value = 0.01;
      comp.release.value = 0.25;
      master = ctx.createGain();
      master.gain.value = muted ? 0 : 0.9;
      master.connect(comp);
      comp.connect(ctx.destination);
      ambientGain = ctx.createGain();
      ambientGain.gain.value = 1;
      ambientGain.connect(master);
      sfxGain = ctx.createGain();
      sfxGain.gain.value = 0.9;
      sfxGain.connect(master);
      noiseBuf = makeNoise(2.5);
      buildAmbient();
    }

    function unlock() {
      if (!AC) return;
      if (!ctx) init();
      if (!ctx) return;
      if (ctx.state === 'suspended') {
        try { ctx.resume(); } catch (e) {}
      }
      if (!muted) startAmbient();
    }

    function setMuted(next) {
      muted = !!next;
      try { localStorage.setItem('nav_sound', muted ? 'off' : 'on'); } catch (e) {}
      if (ctx && master) {
        var t = ctx.currentTime;
        master.gain.cancelScheduledValues(t);
        master.gain.setTargetAtTime(muted ? 0 : 0.9, t, 0.04);
      }
      if (!muted) unlock();
    }

    function tick() {
      if (!ctx || muted) return;
      var t = ctx.currentTime + 0.005;
      var o = ctx.createOscillator();
      o.type = 'sine';
      o.frequency.setValueAtTime(540, t);
      o.frequency.exponentialRampToValueAtTime(280, t + 0.055);
      var og = ctx.createGain();
      og.gain.setValueAtTime(0.0001, t);
      og.gain.linearRampToValueAtTime(0.05, t + 0.004);
      og.gain.exponentialRampToValueAtTime(0.0001, t + 0.07);
      o.connect(og);
      og.connect(sfxGain);
      o.start(t);
      o.stop(t + 0.09);
      var n = ctx.createBufferSource();
      n.buffer = noiseBuf;
      var bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.frequency.value = 1500;
      bp.Q.value = 1.4;
      var ng = ctx.createGain();
      ng.gain.setValueAtTime(0.05, t);
      ng.gain.exponentialRampToValueAtTime(0.0001, t + 0.045);
      n.connect(bp);
      bp.connect(ng);
      ng.connect(sfxGain);
      n.start(t, Math.random() * 1.5, 0.06);
    }

    function cta() {
      if (!ctx || muted) return;
      var t = ctx.currentTime + 0.005;
      var o = ctx.createOscillator();
      o.type = 'sine';
      o.frequency.setValueAtTime(150, t);
      o.frequency.exponentialRampToValueAtTime(52, t + 0.18);
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t);
      g.gain.linearRampToValueAtTime(0.16, t + 0.008);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 0.28);
      o.connect(g);
      g.connect(sfxGain);
      o.start(t);
      o.stop(t + 0.3);
      var n = ctx.createBufferSource();
      n.buffer = noiseBuf;
      n.loop = true;
      var bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.Q.value = 0.9;
      bp.frequency.setValueAtTime(320, t);
      bp.frequency.exponentialRampToValueAtTime(1500, t + 0.16);
      bp.frequency.exponentialRampToValueAtTime(420, t + 0.34);
      var ng = ctx.createGain();
      ng.gain.setValueAtTime(0.0001, t);
      ng.gain.linearRampToValueAtTime(0.1, t + 0.06);
      ng.gain.exponentialRampToValueAtTime(0.0001, t + 0.36);
      n.connect(bp);
      bp.connect(ng);
      ng.connect(sfxGain);
      n.start(t);
      n.stop(t + 0.4);
    }

    function whoosh() {
      if (!ctx || muted) return;
      var t = ctx.currentTime + 0.01;
      var n = ctx.createBufferSource();
      n.buffer = noiseBuf;
      n.loop = true;
      var bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.Q.value = 1.1;
      bp.frequency.setValueAtTime(240, t);
      bp.frequency.exponentialRampToValueAtTime(1400, t + 0.42);
      bp.frequency.exponentialRampToValueAtTime(220, t + 0.95);
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t);
      g.gain.linearRampToValueAtTime(0.17, t + 0.33);
      g.gain.linearRampToValueAtTime(0.0001, t + 0.95);
      n.connect(bp);
      bp.connect(g);
      if (ctx.createStereoPanner) {
        var pan = ctx.createStereoPanner();
        pan.pan.setValueAtTime(-0.7, t);
        pan.pan.linearRampToValueAtTime(0.7, t + 0.9);
        g.connect(pan);
        pan.connect(sfxGain);
      } else {
        g.connect(sfxGain);
      }
      n.start(t);
      n.stop(t + 1.0);
    }

    function chime() {
      if (!ctx || muted) return;
      var t = ctx.currentTime + 0.01;
      [[587.33, 0], [880.0, 0.07]].forEach(function (pair) {
        var t0 = t + pair[1];
        var o = ctx.createOscillator();
        o.type = 'sine';
        o.frequency.value = pair[0];
        var g = ctx.createGain();
        g.gain.setValueAtTime(0.0001, t0);
        g.gain.linearRampToValueAtTime(0.06, t0 + 0.012);
        g.gain.exponentialRampToValueAtTime(0.0001, t0 + 0.9);
        o.connect(g);
        g.connect(sfxGain);
        o.start(t0);
        o.stop(t0 + 1.0);
      });
    }

    return {
      unlock: unlock,
      setMuted: setMuted,
      isMuted: function () { return muted; },
      pause: function () { if (ctx && ctx.state === 'running') { try { ctx.suspend(); } catch (e) {} } },
      resume: function () { if (ctx && !muted && ctx.state === 'suspended') { try { ctx.resume(); } catch (e) {} } },
      tick: tick,
      cta: cta,
      whoosh: whoosh,
      chime: chime
    };
  })();

  function initSound() {
    var btn = document.getElementById('soundToggle');

    function refresh() {
      if (!btn) return;
      var on = !DuneAudio.isMuted();
      btn.setAttribute('aria-pressed', on ? 'true' : 'false');
      btn.setAttribute('aria-label', on ? 'Sound on — tap to mute' : 'Sound off — tap to unmute');
      btn.setAttribute('title', on ? 'Sound on' : 'Sound off');
    }
    refresh();

    // Browsers only allow audio after a gesture: unlock + start ambient on the first one.
    function onFirstGesture() { DuneAudio.unlock(); }
    document.addEventListener('pointerdown', onFirstGesture, { capture: true, passive: true });
    document.addEventListener('keydown', onFirstGesture, { capture: true, passive: true });

    // Every click gets a soft parchment tap; primary actions own their bigger sound.
    document.addEventListener('pointerdown', function (e) {
      if (DuneAudio.isMuted()) return;
      var t = e.target;
      if (!t || !t.closest) return;
      if (t.closest('#soundToggle, .js-download, #brandLink, #refreshBtn')) return;
      DuneAudio.tick();
    }, { capture: true, passive: true });

    // Keyboard activation (Enter/Space) fires click with detail 0, no pointerdown.
    document.addEventListener('click', function (e) {
      if (e.detail !== 0 || DuneAudio.isMuted()) return;
      var t = e.target;
      if (!t || !t.closest) return;
      if (t.closest('#soundToggle, .js-download, #brandLink, #refreshBtn')) return;
      DuneAudio.tick();
    }, true);

    if (btn) {
      btn.addEventListener('click', function () {
        if (DuneAudio.isMuted()) {
          DuneAudio.setMuted(false);
          DuneAudio.chime();
        } else {
          DuneAudio.tick();
          DuneAudio.setMuted(true);
        }
        refresh();
      });
    }

    document.addEventListener('visibilitychange', function () {
      if (document.hidden) DuneAudio.pause();
      else DuneAudio.resume();
    });
  }

  /* ======================================================================
     Nav state + scroll reveal
     ====================================================================== */

  function initNav() {
    var nav = document.getElementById('nav');
    if (!nav) return;
    function onScroll() {
      nav.classList.toggle('is-scrolled', window.scrollY > 16);
    }
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
  }

  function initReveal() {
    var els = document.querySelectorAll('.reveal');
    if (!els.length) return;
    if (prefersReduced() || !('IntersectionObserver' in window)) return;
    var root = document.documentElement;
    root.classList.add('js-reveal');
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) {
          entry.target.classList.add('is-visible');
          io.unobserve(entry.target);
        }
      });
    }, { threshold: 0.12, rootMargin: '0px 0px -6% 0px' });
    els.forEach(function (el) { io.observe(el); });

    if (reduceMQ && reduceMQ.addEventListener) {
      reduceMQ.addEventListener('change', function () {
        if (prefersReduced()) {
          root.classList.remove('js-reveal');
          io.disconnect();
        }
      });
    }
  }

  /* ======================================================================
     Boot
     ====================================================================== */

  initSandstorm();
  initHeroScene();
  initSound();
  initDownload();
  initPullRefresh();
  initNav();
  initIntro();
  initReveal();
})();
