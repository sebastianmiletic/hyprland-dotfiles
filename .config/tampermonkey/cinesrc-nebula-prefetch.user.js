// ==UserScript==
// @name         CineSrc Nebula Prefetch
// @namespace    https://opencloud.local/cinesrc-nebula
// @version      1.6.0
// @description  Makes CineSrc Nebula 1080p playback smooth by prefetching ahead, caching in memory, and resuming stalled CDN segments.
// @match        https://cinesrc.st/embed/*
// @run-at       document-start
// @grant        none
// ==/UserScript==

(function () {
  'use strict';

  const W = (typeof unsafeWindow !== 'undefined' && unsafeWindow) || window;
  if (W.__ocNebulaPrefetchV1) return;
  W.__ocNebulaPrefetchV1 = true;

  const NativeXHR = W.XMLHttpRequest;
  const NEBULA_HOST = 'nebula.bright67.online';
  const SEGMENT_PATH = /\/playlist_\d+\.(?:png|jpe?g)$/i;
  const LOOKAHEAD = 40;        // 40 four-second segments = ~2.7 minutes ahead
  const START_SEGMENTS = 8;    // buffer 8 fragments (~32s) before starting Hls load
  const CONCURRENCY = 10;
  const STALL_MS = 5000;
  const ATTEMPT_MS = 10000;    // force a Range resume even if bytes are trickling
  const MAX_ATTEMPTS = 12;

  const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

  function isNebulaSegment(url) {
    try {
      const u = new URL(url, location.href);
      return u.hostname === NEBULA_HOST && SEGMENT_PATH.test(u.pathname);
    } catch (_) {
      return false;
    }
  }

  // Fetch a Nebula segment with parallel HTTP Range requests. Some CDN
  // objects become unusably slow on a single full GET while small ranges (and
  // retries/splits on a fresh request) complete quickly. Chunks are fetched
  // in parallel; a failing chunk is retried, then split into smaller ranges.
  const SEG_CHUNK = 196608;     // 192 KiB per range request
  const SEG_MIN_CHUNK = 8192;   // split down to 8 KiB before giving up
  const SEG_CHUNK_TIMEOUT = 1500;
  const SEG_CHUNK_RETRIES = 8;
  const SEG_TOTAL_RETRIES = 5;
  const SEG_SEGMENT_RETRIES = 3;
  const SEG_PARALLEL = 4;       // range requests in flight per segment

  async function mapLimit(items, limit, fn) {
    const results = new Array(items.length);
    let next = 0;
    async function worker() {
      while (true) {
        const i = next++;
        if (i >= items.length) break;
        results[i] = await fn(items[i], i);
      }
    }
    const workers = [];
    for (let i = 0; i < Math.min(limit, items.length); i++) workers.push(worker());
    await Promise.all(workers);
    return results;
  }

  async function fetchBuffer(url) {
    let lastErr = null;

    const getTotal = async () => {
      let err = null;
      for (let attempt = 0; attempt < SEG_TOTAL_RETRIES; attempt++) {
        const ctrl = new AbortController();
        const timer = setTimeout(() => { try { ctrl.abort(new Error('total timeout')); } catch (_) {} }, 5000);
        try {
          const res = await fetch(url, {
            cache: 'no-store',
            headers: { Range: 'bytes=0-0' },
            signal: ctrl.signal,
            credentials: 'omit'
          });
          if (!res.ok) throw new Error(`HTTP ${res.status}`);
          const cr = res.headers.get('content-range') || '';
          await res.arrayBuffer();
          clearTimeout(timer);
          const fromRange = parseInt(cr.split('/').pop(), 10);
          if (Number.isFinite(fromRange) && fromRange > 0) return fromRange;
          const fromLength = parseInt(res.headers.get('content-length') || '0', 10);
          if (Number.isFinite(fromLength) && fromLength > 0) return fromLength;
          throw new Error('Missing segment length');
        } catch (e) {
          clearTimeout(timer);
          err = e;
          await sleep(100 + attempt * 100);
        }
      }
      throw err || new Error('Could not determine segment length');
    };

    const fetchRangeOnce = async (a, b, retry) => {
      const ctrl = new AbortController();
      const timer = setTimeout(() => { try { ctrl.abort(new Error('chunk timeout')); } catch (_) {} }, SEG_CHUNK_TIMEOUT);
      try {
        const requestUrl = retry > 0
          ? `${url}${url.includes('?') ? '&' : '?'}rc=${retry}_${Date.now()}`
          : url;
        const res = await fetch(requestUrl, {
          cache: 'no-store',
          headers: { Range: `bytes=${a}-${b}` },
          signal: ctrl.signal,
          credentials: 'omit'
        });
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const buf = new Uint8Array(await res.arrayBuffer());
        clearTimeout(timer);
        if (buf.byteLength !== b - a + 1) throw new Error(`Short range ${buf.byteLength}/${b - a + 1}`);
        return buf;
      } catch (e) {
        clearTimeout(timer);
        throw e;
      }
    };

    const getRange = async (a, b) => {
      let err = null;
      for (let attempt = 0; attempt < SEG_CHUNK_RETRIES; attempt++) {
        try {
          return await fetchRangeOnce(a, b, attempt);
        } catch (e) {
          err = e;
        }
      }
      if (b - a + 1 > SEG_MIN_CHUNK) {
        const mid = (a + b) >> 1;
        const [left, right] = await Promise.all([getRange(a, mid), getRange(mid + 1, b)]);
        const out = new Uint8Array(left.byteLength + right.byteLength);
        out.set(left, 0);
        out.set(right, left.byteLength);
        return out;
      }
      throw err || new Error(`Nebula range ${a}-${b} failed after retries`);
    };

    for (let segAttempt = 0; segAttempt < SEG_SEGMENT_RETRIES; segAttempt++) {
      try {
        const total = await getTotal();
        const ranges = [];
        for (let a = 0; a < total; a += SEG_CHUNK) {
          ranges.push([a, Math.min(total - 1, a + SEG_CHUNK - 1)]);
        }
        const parts = await mapLimit(ranges, SEG_PARALLEL, ([a, b]) => getRange(a, b));
        const out = new Uint8Array(total);
        let pos = 0;
        for (const part of parts) {
          out.set(part, pos);
          pos += part.byteLength;
        }
        if (pos !== total) throw new Error(`Nebula segment length mismatch ${pos}/${total}`);
        return out.buffer;
      } catch (e) {
        lastErr = e;
        if (segAttempt + 1 < SEG_SEGMENT_RETRIES) await sleep(150 + segAttempt * 150);
      }
    }
    throw lastErr || new Error('Nebula segment failed');
  }

  // ---------------------------------------------------------------------------
  // Shared in-memory segment cache. Hls.js requests are served from here, and
  // the prefetcher fills it ahead of playback.
  // ---------------------------------------------------------------------------
  const segMem = new Map();       // url -> ArrayBuffer
  const segInflight = new Map();  // url -> { promise, gen }
  let currentEngine = null;
  let engineSeq = 0;

  function ensureSegment(url) {
    if (segMem.has(url)) return Promise.resolve(segMem.get(url));
    const existing = segInflight.get(url);
    if (existing) return existing.promise;
    const gen = currentEngine ? currentEngine.gen : 0;
    const promise = fetchBuffer(url).then(
      buf => {
        segInflight.delete(url);
        if (currentEngine && currentEngine.gen === gen) segMem.set(url, buf);
        return buf;
      },
      err => {
        segInflight.delete(url);
        throw err;
      }
    );
    segInflight.set(url, { promise, gen });
    return promise;
  }

  // ---------------------------------------------------------------------------
  // Minimal XMLHttpRequest wrapper. Only Nebula segment requests are handled
  // here; everything else is delegated to the real XMLHttpRequest.
  // ---------------------------------------------------------------------------
  class OCNebulaXHR {
    constructor() {
      this._native = null;
      this._url = '';
      this._aborted = false;
      this._responseType = '';
      this._withCredentials = false;
      this._timeout = 0;
      this._headers = {};
      this.readyState = 0;
      this.status = 0;
      this.statusText = '';
      this.response = null;
      this.responseURL = '';
      this.onreadystatechange = null;
      this.onprogress = null;
      this.onload = null;
      this.onerror = null;
      this.ontimeout = null;
      this.onabort = null;
    }

    get responseType() {
      return this._native ? this._native.responseType : this._responseType;
    }
    set responseType(value) {
      this._responseType = value;
      if (this._native) this._native.responseType = value;
    }
    get withCredentials() {
      return this._native ? this._native.withCredentials : this._withCredentials;
    }
    set withCredentials(value) {
      this._withCredentials = !!value;
      if (this._native) this._native.withCredentials = !!value;
    }
    get timeout() {
      return this._native ? this._native.timeout : this._timeout;
    }
    set timeout(value) {
      this._timeout = value;
      if (this._native) this._native.timeout = value;
    }

    _syncNative() {
      if (!this._native) return;
      this.readyState = this._native.readyState;
      this.status = this._native.status;
      this.statusText = this._native.statusText;
      this.response = this._native.response;
      this.responseURL = this._native.responseURL;
    }

    open(method, url, async) {
      this._url = String(url);
      this.responseURL = this._url;
      this._aborted = false;
      if (!isNebulaSegment(this._url)) {
        this._native = new NativeXHR();
        this._native.open(method, url, async !== false);
        this._native.onreadystatechange = () => {
          this._syncNative();
          if (this.onreadystatechange && !this._aborted) this.onreadystatechange.call(this, { target: this });
        };
        this._native.onprogress = event => {
          this._syncNative();
          if (this.onprogress && !this._aborted) this.onprogress.call(this, event);
        };
        return;
      }
      this._native = null;
      this.readyState = 1;
      this.status = 0;
      this.statusText = '';
      this.response = null;
    }

    setRequestHeader(name, value) {
      if (this._native) this._native.setRequestHeader(name, value);
      else this._headers[name] = value;
    }

    getResponseHeader(name) {
      if (this._native) return this._native.getResponseHeader(name);
      const n = String(name).toLowerCase();
      if (n === 'content-type') return 'application/octet-stream';
      if (n === 'content-length' && this.response && this.response.byteLength != null) {
        return String(this.response.byteLength);
      }
      return null;
    }

    getAllResponseHeaders() {
      if (this._native) return this._native.getAllResponseHeaders();
      return '';
    }

    send(body) {
      if (this._native) {
        this._native.send(body);
        return;
      }
      const url = this._url;
      this._aborted = false;
      this.status = 200;
      this.statusText = 'OK';

      // Signal headers received immediately. Fetch completion still controls
      // readyState=4, and this keeps Hls.js on its long load timeout while a
      // slow/stalled segment is resumed in the background.
      this.readyState = 2;
      queueMicrotask(() => {
        if (!this._aborted && this.readyState >= 2) {
          if (this.onreadystatechange) this.onreadystatechange.call(this, { target: this });
        }
      });

      Promise.all([ensureSegment(url), waitForGate()]).then(
        ([buf]) => {
          if (this._aborted) return;
          this.status = 200;
          this.statusText = 'OK';
          this.response = (this.responseType === 'arraybuffer' || !this.responseType)
            ? buf
            : new TextDecoder().decode(buf);
          this.readyState = 4;
          if (this.onreadystatechange) this.onreadystatechange.call(this, { target: this });
          if (typeof this.onload === 'function') {
            const len = buf.byteLength;
            this.onload.call(this, { target: this, loaded: len, total: len, lengthComputable: true });
          }
        },
        err => {
          if (this._aborted) return;
          this.status = 0;
          this.statusText = String(err && err.message || err);
          this.readyState = 4;
          if (this.onreadystatechange) this.onreadystatechange.call(this, { target: this });
          if (typeof this.onerror === 'function') this.onerror.call(this, { target: this });
        }
      );
    }

    abort() {
      this._aborted = true;
      if (this._native) {
        try { this._native.abort(); } catch (_) {}
      }
      this.readyState = 0;
    }
  }

  OCNebulaXHR.UNSENT = 0;
  OCNebulaXHR.OPENED = 1;
  OCNebulaXHR.HEADERS_RECEIVED = 2;
  OCNebulaXHR.LOADING = 3;
  OCNebulaXHR.DONE = 4;
  W.XMLHttpRequest = OCNebulaXHR;

  // ---------------------------------------------------------------------------
  // Playlist parsing and prefetch engine
  // ---------------------------------------------------------------------------
  function parseAttrs(line) {
    const attrs = {};
    const body = line.slice(line.indexOf(':') + 1);
    const re = /([A-Z0-9-]+)=("[^"]*"|[^,]*)/g;
    let m;
    while ((m = re.exec(body))) {
      let v = m[2];
      if (v.startsWith('"') && v.endsWith('"')) v = v.slice(1, -1);
      attrs[m[1]] = v;
    }
    return attrs;
  }

  async function fetchText(url) {
    let lastErr = null;
    for (let attempt = 0; attempt < 4; attempt++) {
      const ctrl = new AbortController();
      const timer = setTimeout(() => { try { ctrl.abort(new Error('playlist timeout')); } catch (_) {} }, 5000);
      try {
        const requestUrl = attempt > 0
          ? `${url}${url.includes('?') ? '&' : '?'}pt=${attempt}_${Date.now()}`
          : url;
        const res = await fetch(requestUrl, {
          cache: 'no-store',
          credentials: 'omit',
          signal: ctrl.signal
        });
        if (!res.ok) throw new Error(`HTTP ${res.status} for ${url}`);
        const txt = await res.text();
        clearTimeout(timer);
        return txt;
      } catch (e) {
        clearTimeout(timer);
        lastErr = e;
        await sleep(150 + attempt * 150);
      }
    }
    throw lastErr || new Error(`Could not load playlist ${url}`);
  }

  function parseMediaPlaylist(text, baseUrl) {
    const items = [];
    let expect = false;
    let dur = 0;
    let acc = 0;
    for (const raw of text.split(/\r?\n/)) {
      const line = raw.trim();
      if (!line) continue;
      if (line.startsWith('#EXTINF:')) {
        dur = parseFloat(line.slice(8));
        expect = true;
      } else if (expect && !line.startsWith('#')) {
        items.push({
          url: new URL(line, baseUrl).href,
          dur,
          start: acc
        });
        acc += dur;
        expect = false;
      }
    }
    return items;
  }

  async function parseMaster(masterUrl) {
    const txt = await fetchText(masterUrl);
    if (!txt.includes('#EXT-X-STREAM-INF')) {
      return { variants: [{ url: masterUrl, height: 1080, bandwidth: 0 }], audio: null };
    }
    const lines = txt.split(/\r?\n/);
    const variants = [];
    let audio = null;
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i].trim();
      if (!line) continue;
      if (line.startsWith('#EXT-X-MEDIA:')) {
        const attrs = parseAttrs(line);
        if (attrs.TYPE === 'AUDIO' && attrs.DEFAULT === 'YES' && attrs.URI) {
          audio = new URL(attrs.URI, masterUrl).href;
        }
      } else if (line.startsWith('#EXT-X-STREAM-INF:')) {
        const attrs = parseAttrs(line);
        let j = i + 1;
        while (j < lines.length) {
          const next = lines[j].trim();
          if (next && !next.startsWith('#')) break;
          j++;
        }
        if (j < lines.length) {
          const url = new URL(lines[j].trim(), masterUrl).href;
          const res = (attrs.RESOLUTION || '').toLowerCase().split('x');
          variants.push({
            url,
            height: parseInt(res[1] || '0', 10) || 0,
            bandwidth: parseInt(attrs.BANDWIDTH || '0', 10) || 0
          });
          i = j;
        }
      }
    }
    variants.sort((a, b) => (b.height - a.height) || (b.bandwidth - a.bandwidth));
    if (!variants.length) variants.push({ url: masterUrl, height: 1080, bandwidth: 0 });
    return { variants, audio };
  }

  function findIndex(items, time) {
    if (!items || !items.length) return 0;
    for (let i = 0; i < items.length; i++) {
      if (time < items[i].start + items[i].dur - 0.0001) return i;
    }
    return items.length - 1;
  }

  function openGate(eng) {
    if (!eng || eng.gateOpen) return;
    eng.gateOpen = true;
    const waiters = eng.gateWaiters || [];
    eng.gateWaiters = [];
    for (const resolve of waiters) {
      try { resolve(); } catch (_) {}
    }
  }

  function waitForGate() {
    const eng = currentEngine;
    if (!eng || eng.gateOpen) return Promise.resolve();
    return new Promise(resolve => {
      if (!eng.gateWaiters) eng.gateWaiters = [];
      eng.gateWaiters.push(resolve);
    });
  }

  function countReadyPrefix(eng) {
    if (!eng || !eng.refItems) return 0;
    let n = 0;
    for (let i = eng.cursor; i < eng.refItems.length; i++) {
      const hd = eng.hdList && eng.hdList.items[i];
      const audio = eng.audioList && eng.audioList.items[i];
      if (!hd || !segMem.has(hd.url)) break;
      if (eng.audioList && (!audio || !segMem.has(audio.url))) break;
      if (i === eng.cursor) {
        let altReady = true;
        for (const list of eng.altLists || []) {
          const alt = list.items[i];
          if (alt && !segMem.has(alt.url)) { altReady = false; break; }
        }
        if (!altReady) break;
      }
      n += 1;
      if (n >= START_SEGMENTS) break;
    }
    return n;
  }

  function maybeOpenGate(eng) {
    if (!eng || eng.gateOpen || !eng.refItems) return;
    const remaining = Math.max(0, eng.refItems.length - eng.cursor);
    const needed = Math.min(START_SEGMENTS, remaining);
    if (countReadyPrefix(eng) >= needed) openGate(eng);
  }

  function stopEngine() {
    if (currentEngine) {
      openGate(currentEngine);
      currentEngine.stopped = true;
      if (currentEngine.timer) clearInterval(currentEngine.timer);
      currentEngine = null;
    }
    segMem.clear();
    segInflight.clear();
  }

  function enqueueOne(eng, url) {
    if (!url) return;
    if (segMem.has(url) || eng.queued.has(url) || segInflight.has(url)) return;
    eng.queued.add(url);
    eng.queue.push(url);
  }

  function enqueueRange(eng, from, to) {
    if (!eng.refItems) return;
    const total = eng.refItems.length;
    const a = Math.max(0, from);
    const b = Math.min(total, to);
    for (let idx = a; idx < b; idx++) {
      // Always prioritise best-quality video + audio in index order. The
      // fallback video level is only prefetched for the immediate startup /
      // playhead window so its tasks cannot delay the main 1080p pipeline.
      const hd = eng.hdList && eng.hdList.items[idx];
      if (hd) enqueueOne(eng, hd.url);
      const audio = eng.audioList && eng.audioList.items[idx];
      if (audio) enqueueOne(eng, audio.url);
      if (idx < eng.altUntil) {
        for (const list of eng.altLists || []) {
          const item = list.items[idx];
          if (item) enqueueOne(eng, item.url);
        }
      }
    }
  }

  function forceBestLevel(eng) {
    const hls = eng.hls;
    if (!hls || !Array.isArray(hls.levels) || !hls.levels.length) return;
    let best = 0;
    let score = -1;
    for (let i = 0; i < hls.levels.length; i++) {
      const l = hls.levels[i];
      const s = (l.height || 0) * 1e9 + (l.bitrate || 0);
      if (s > score) { score = s; best = i; }
    }
    if (eng.enforcedLevel === best) return;
    eng.enforcedLevel = best;
    try {
      hls.startLevel = best;
      hls.nextLoadLevel = best;
      hls.loadLevel = best;
      hls.currentLevel = best;
    } catch (_) {}
  }

  function startWorkers(eng) {
    while (eng.workers < CONCURRENCY) {
      eng.workers += 1;
      (async () => {
        while (!eng.stopped && currentEngine === eng) {
          const url = eng.queue.shift();
          if (!url) {
            await sleep(120);
            continue;
          }
          eng.queued.delete(url);
          if (segMem.has(url)) continue;
          const meta = eng.urlMeta.get(url);
          if (meta && (meta.index < eng.cursor - 2 || meta.index >= eng.cursor + LOOKAHEAD + 6)) continue;
          try {
            await ensureSegment(url);
            eng.completed += 1;
          } catch (err) {
            eng.failed += 1;
            if (eng.debug) console.warn('[OC Nebula] prefetch failed', url, err);
          }
          if (currentEngine === eng) maybeOpenGate(eng);
        }
        eng.workers -= 1;
      })();
    }
  }

  function tick(eng) {
    if (eng.stopped || currentEngine !== eng || !eng.refItems) return;
    const media = eng.hls && eng.hls.media;
    if (media && Number.isFinite(media.currentTime)) {
      const ct = media.currentTime;
      if (eng.startTime <= 1 || ct > 1) eng.started = true;
      if (eng.started) {
        const idx = findIndex(eng.refItems, ct);
        if (eng.cursor == null || Math.abs(idx - eng.cursor) > 2) {
          eng.cursor = idx;
        } else if (idx > eng.cursor) {
          eng.cursor = idx;
        }
      }
    }
    if (eng.cursor == null) return;
    forceBestLevel(eng);
    // Keep the current and next two fallback-level fragments covered as well,
    // then move on. Main 1080p + audio tasks always take queue priority.
    eng.altUntil = Math.max(eng.altUntil || 0, eng.cursor + 1);
    enqueueRange(eng, eng.cursor, eng.cursor + LOOKAHEAD);
    maybeOpenGate(eng);

    // Release buffers that are well behind the playhead or far outside the
    // active lookahead window.
    for (const url of Array.from(segMem.keys())) {
      const meta = eng.urlMeta.get(url);
      if (!meta) continue;
      if (meta.index < eng.cursor - 2 || meta.index >= eng.cursor + LOOKAHEAD + 6) {
        segMem.delete(url);
      }
    }
  }

  async function startEngine(hls) {
    if (!hls || !hls.url) return;
    const masterUrl = String(hls.url);
    if (!masterUrl.includes(NEBULA_HOST)) return;
    if (currentEngine && currentEngine.hls === hls) return;

    stopEngine();
    const eng = {
      hls,
      gen: ++engineSeq,
      stopped: false,
      started: false,
      startTime: 0,
      cursor: null,
      queue: [],
      queued: new Set(),
      workers: 0,
      completed: 0,
      failed: 0,
      gateOpen: false,
      gateWaiters: [],
      timer: null,
      refItems: null,
      allLists: [],
      hdList: null,
      altLists: [],
      audioList: null,
      altUntil: 0,
      enforcedLevel: null,
      urlMeta: new Map(),
      debug: false
    };
    currentEngine = eng;

    try {
      const { variants, audio } = await parseMaster(masterUrl);
      if (eng.stopped) return;

      const playlists = [];
      for (const v of variants) {
        const text = await fetchText(v.url);
        if (eng.stopped) return;
        playlists.push({ ...v, items: parseMediaPlaylist(text, v.url) });
      }
      let audioItems = null;
      if (audio) {
        const text = await fetchText(audio);
        if (eng.stopped) return;
        audioItems = parseMediaPlaylist(text, audio);
      }
      if (eng.stopped) return;

      // Highest quality video playlist is the reference timeline.
      playlists.sort((a, b) => (b.height - a.height) || (b.bandwidth - a.bandwidth));
      const ref = playlists[0].items;
      if (!ref.length) { openGate(eng); return; }

      eng.refItems = ref;
      eng.hdList = { kind: 'video', height: playlists[0].height, items: playlists[0].items };
      eng.altLists = playlists.slice(1).map(p => ({ kind: 'video', height: p.height, items: p.items }));
      eng.audioList = audioItems && audioItems.length ? { kind: 'audio', height: null, items: audioItems } : null;
      eng.allLists = [eng.hdList, ...eng.altLists, eng.audioList].filter(Boolean);

      for (const list of eng.allLists) {
        for (let i = 0; i < list.items.length; i++) {
          eng.urlMeta.set(list.items[i].url, { index: i, kind: list.kind, height: list.height });
        }
      }

      const urlTime = Number(new URL(location.href).searchParams.get('t'));
      eng.startTime = Number.isFinite(urlTime) && urlTime > 0 ? urlTime : 0;
      let startIdx = findIndex(ref, eng.startTime);
      eng.cursor = startIdx;
      eng.altUntil = startIdx + 1;

      // Start prefetching before Hls.js asks for its first fragment.
      enqueueRange(eng, startIdx, startIdx + LOOKAHEAD);
      startWorkers(eng);
      eng.timer = setInterval(() => tick(eng), 700);
      tick(eng);
    } catch (err) {
      openGate(eng);
      if (!eng.stopped) console.warn('[OC Nebula] prefetch init failed', err);
    }
  }

  // Expose a tiny debug hook for diagnostics.
  W.__ocNebulaDebug = () => currentEngine ? {
    gen: currentEngine.gen,
    cursor: currentEngine.cursor,
    startTime: currentEngine.startTime,
    queue: currentEngine.queue.length,
    queued: currentEngine.queued.size,
    mem: segMem.size,
    inflight: segInflight.size,
    completed: currentEngine.completed,
    failed: currentEngine.failed,
    lists: currentEngine.allLists.map(l => ({ kind: l.kind, height: l.height, count: l.items.length }))
  } : null;

  // Hook the Hls.js instance the CineSrc player exposes on window.
  let hlsValue = W.__cinesrcHls;
  try {
    Object.defineProperty(W, '__cinesrcHls', {
      configurable: true,
      enumerable: true,
      get() { return hlsValue; },
      set(value) {
        hlsValue = value;
        if (value && typeof value === 'object') {
          startEngine(value);
        } else if (!value) {
          stopEngine();
        }
      }
    });
  } catch (err) {
    console.warn('[OC Nebula] could not hook __cinesrcHls', err);
  }
  if (hlsValue && typeof hlsValue === 'object') startEngine(hlsValue);
})();
