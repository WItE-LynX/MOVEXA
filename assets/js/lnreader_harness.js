// LNReader harness: an async fetch bridge + a require() shim so a real
// LNReader plugin (CommonJS) runs unmodified in QuickJS. Loaded AFTER the
// cheerio bundle (which sets globalThis.__cheerio / __htmlparser2).
//
// The JS<->Dart message channel (sendMessage/onMessage) only works on a real
// device, not on the host QuickJS FFI runtime — so fetch goes through an
// outbox the Dart driver polls with __drainOutbox() and answers with
// __resolveFetch(id, json). See LnReaderRuntime.call() for the driver loop.

globalThis.__pendingFetch = {};
globalThis.__fetchSeq = 0;
globalThis.__outbox = [];
globalThis.__drainOutbox = function () {
  var o = globalThis.__outbox;
  globalThis.__outbox = [];
  return JSON.stringify(o);
};
globalThis.__resolveFetch = function (id, json) {
  var p = globalThis.__pendingFetch[id];
  if (!p) return;
  delete globalThis.__pendingFetch[id];
  try { p.resolve(JSON.parse(json)); } catch (e) { p.reject(e); }
};
globalThis.__rejectFetch = function (id, msg) {
  var p = globalThis.__pendingFetch[id];
  if (!p) return;
  delete globalThis.__pendingFetch[id];
  p.reject(new Error(msg));
};

// ── Timers ───────────────────────────────────────────────────────────────────
// Plugins use setTimeout() for request deadlines (AbortController.abort after
// 4s) and retry/back-off delays inside awaited promises. The host QuickJS
// runtime has no working timer loop (and no clearTimeout at all), so timers
// are queued here and fired by the Dart driver through __runTimers(nowMs).
globalThis.__timers = {};
globalThis.__timerSeq = 0;
globalThis.__setTimer = function (fn, delay, args, repeat) {
  var id = ++globalThis.__timerSeq;
  var ms = Number(delay);
  if (!(ms >= 0)) ms = 0;
  globalThis.__timers[id] = {
    fn: fn,
    args: args || [],
    delay: ms,
    repeat: !!repeat,
    due: Date.now() + ms,
  };
  return id;
};
globalThis.setTimeout = function (fn, delay) {
  return globalThis.__setTimer(
    fn, delay, Array.prototype.slice.call(arguments, 2), false
  );
};
globalThis.setInterval = function (fn, delay) {
  return globalThis.__setTimer(
    fn, delay, Array.prototype.slice.call(arguments, 2), true
  );
};
globalThis.clearTimeout = function (id) { delete globalThis.__timers[id]; };
globalThis.clearInterval = globalThis.clearTimeout;
// Fires due timers and returns how many ran. Chained zero-delay timers are
// drained in the same call (bounded), capped at 500 callbacks per pump.
globalThis.__runTimers = function (nowMs) {
  var now = typeof nowMs === 'number' ? nowMs : Date.now();
  var ran = 0;
  for (var pass = 0; pass < 32; pass++) {
    var due = [];
    for (var id in globalThis.__timers) {
      var t = globalThis.__timers[id];
      if (t && t.due <= now) due.push(id);
    }
    if (!due.length) break;
    due.sort(function (a, b) {
      return globalThis.__timers[a].due - globalThis.__timers[b].due;
    });
    for (var i = 0; i < due.length; i++) {
      var tid = due[i];
      var task = globalThis.__timers[tid];
      if (!task) continue;
      if (task.repeat) {
        task.due = now + Math.max(1, task.delay);
      } else {
        delete globalThis.__timers[tid];
      }
      ran++;
      try {
        if (typeof task.fn === 'function') task.fn.apply(null, task.args);
      } catch (e) {
        if (globalThis.console && console.error) console.error('timer error', e);
      }
      if (ran >= 500) return ran;
    }
  }
  return ran;
};

// ── AbortController / AbortSignal ────────────────────────────────────────────
// 70+ plugins wrap fetchApi in `const c = new AbortController();
// setTimeout(() => c.abort(), 4000); fetchApi(url, { signal: c.signal })`.
// abort() rejects the matching pending fetch immediately.
function __abortError() {
  var err = new Error('The operation was aborted.');
  err.name = 'AbortError';
  return err;
}
function __AbortSignal() {
  this.aborted = false;
  this.reason = undefined;
  this.onabort = null;
  this._listeners = [];
}
__AbortSignal.prototype.addEventListener = function (type, fn) {
  if (type === 'abort' && typeof fn === 'function') this._listeners.push(fn);
};
__AbortSignal.prototype.removeEventListener = function (type, fn) {
  if (type !== 'abort') return;
  this._listeners = this._listeners.filter(function (f) { return f !== fn; });
};
__AbortSignal.prototype.throwIfAborted = function () {
  if (this.aborted) throw this.reason || __abortError();
};
__AbortSignal.prototype.dispatchEvent = function () { return true; };
function __AbortController() {
  this.signal = new __AbortSignal();
}
__AbortController.prototype.abort = function (reason) {
  var s = this.signal;
  if (s.aborted) return;
  s.aborted = true;
  s.reason = reason !== undefined ? reason : __abortError();
  var ls = s._listeners.slice();
  s._listeners = [];
  for (var i = 0; i < ls.length; i++) {
    try { ls[i].call(s, { type: 'abort', target: s }); } catch (e) {}
  }
  if (typeof s.onabort === 'function') {
    try { s.onabort({ type: 'abort', target: s }); } catch (e) {}
  }
};
globalThis.AbortController = __AbortController;
globalThis.AbortSignal = __AbortSignal;

// ── URL / URLSearchParams ────────────────────────────────────────────────────
// The bundle ships a minimal URL shim whose searchParams are a detached copy
// and whose href never reflects later searchParams.set()/append() calls.
// Plugins build paginated/filtered URLs with `url.searchParams.set('page', n)`
// and then fetch url.toString(), so replacements below keep everything in sync.
function __urlIterator(items) {
  var i = 0;
  var it = {
    next: function () {
      return i < items.length
        ? { value: items[i++], done: false }
        : { value: undefined, done: true };
    },
  };
  if (typeof Symbol !== 'undefined' && Symbol.iterator) {
    it[Symbol.iterator] = function () { return it; };
  }
  return it;
}

function __URLSearchParams(init) {
  this._p = [];
  var self = this;
  if (init === undefined || init === null) return;
  if (typeof init === 'string') {
    init.replace(/^\?/, '').split('&').forEach(function (pair) {
      if (!pair) return;
      var i = pair.indexOf('=');
      var k = i < 0 ? pair : pair.slice(0, i);
      var v = i < 0 ? '' : pair.slice(i + 1);
      try {
        self._p.push([
          decodeURIComponent(k.replace(/\+/g, ' ')),
          decodeURIComponent(v.replace(/\+/g, ' ')),
        ]);
      } catch (e) {
        self._p.push([k, v]);
      }
    });
  } else if (init instanceof __URLSearchParams) {
    init._p.forEach(function (p) { self._p.push([p[0], p[1]]); });
  } else if (Array.isArray(init)) {
    init.forEach(function (p) { self.append(p[0], p[1]); });
  } else if (typeof init === 'object') {
    Object.keys(init).forEach(function (k) { self._p.push([k, String(init[k])]); });
  }
}
__URLSearchParams.prototype.append = function (k, v) {
  this._p.push([String(k), String(v)]);
};
__URLSearchParams.prototype.delete = function (k) {
  var key = String(k);
  this._p = this._p.filter(function (x) { return x[0] !== key; });
};
__URLSearchParams.prototype.get = function (k) {
  var key = String(k);
  for (var i = 0; i < this._p.length; i++) {
    if (this._p[i][0] === key) return this._p[i][1];
  }
  return null;
};
__URLSearchParams.prototype.getAll = function (k) {
  var key = String(k);
  return this._p.filter(function (x) { return x[0] === key; })
    .map(function (x) { return x[1]; });
};
__URLSearchParams.prototype.has = function (k) {
  var key = String(k);
  for (var i = 0; i < this._p.length; i++) {
    if (this._p[i][0] === key) return true;
  }
  return false;
};
__URLSearchParams.prototype.set = function (k, v) {
  var key = String(k);
  var val = String(v);
  var found = false;
  var out = [];
  for (var i = 0; i < this._p.length; i++) {
    if (this._p[i][0] !== key) { out.push(this._p[i]); continue; }
    if (!found) { out.push([key, val]); found = true; }
  }
  if (!found) out.push([key, val]);
  this._p = out;
};
__URLSearchParams.prototype.sort = function () {
  this._p.sort(function (a, b) {
    return a[0] < b[0] ? -1 : (a[0] > b[0] ? 1 : 0);
  });
};
__URLSearchParams.prototype.forEach = function (cb, thisArg) {
  this._p.slice().forEach(function (x) { cb.call(thisArg, x[1], x[0], this); }, this);
};
__URLSearchParams.prototype.entries = function () {
  return __urlIterator(this._p.map(function (x) { return [x[0], x[1]]; }));
};
__URLSearchParams.prototype.keys = function () {
  return __urlIterator(this._p.map(function (x) { return x[0]; }));
};
__URLSearchParams.prototype.values = function () {
  return __urlIterator(this._p.map(function (x) { return x[1]; }));
};
__URLSearchParams.prototype.toString = function () {
  return this._p.map(function (x) {
    return encodeURIComponent(x[0]) + '=' + encodeURIComponent(x[1]);
  }).join('&');
};
if (typeof Symbol !== 'undefined' && Symbol.iterator) {
  __URLSearchParams.prototype[Symbol.iterator] = __URLSearchParams.prototype.entries;
}

function __normalizeUrlPath(path) {
  var lead = path.charAt(0) === '/';
  var segs = (path || '').split('/');
  var out = [];
  for (var i = 0; i < segs.length; i++) {
    var s = segs[i];
    if (s === '.') {
      if (i === segs.length - 1) out.push('');
      continue;
    }
    if (s === '..') {
      if (out.length > (lead ? 1 : 0)) out.pop();
      if (i === segs.length - 1) out.push('');
      continue;
    }
    out.push(s);
  }
  var res = out.join('/');
  if (lead && res.charAt(0) !== '/') res = '/' + res;
  return res || (lead ? '/' : '');
}

function __URL(url, base) {
  var input = String(url === undefined || url === null ? '' : url)
    .replace(/^\s+|\s+$/g, '');
  var baseUrl = null;
  if (base !== undefined && base !== null && String(base) !== '') {
    baseUrl = base instanceof __URL ? base : new __URL(String(base));
  }
  var scheme, auth, path, query = '', hash = '';
  var m = /^([a-zA-Z][a-zA-Z0-9+.-]*:)(\/\/)?([^\/?#]*)?([^?#]*)(\?[^#]*)?(#.*)?$/.exec(input);
  if (m && m[1] && m[2]) {
    scheme = m[1].toLowerCase();
    auth = m[3] || '';
    path = m[4] || '/';
    query = m[5] || '';
    hash = m[6] || '';
  } else if (m && m[1]) {
    // Scheme without authority (mailto:, data:, ...).
    scheme = m[1].toLowerCase();
    auth = null;
    path = (m[3] || '') + (m[4] || '');
    query = m[5] || '';
    hash = m[6] || '';
  } else {
    if (!baseUrl) throw new TypeError('Invalid URL: ' + input);
    if (input === '') {
      scheme = baseUrl.protocol;
      auth = baseUrl._auth;
      path = baseUrl.pathname;
      query = baseUrl.searchParams.toString() ? '?' + baseUrl.searchParams.toString() : '';
      hash = baseUrl.hash;
    } else {
      scheme = baseUrl.protocol;
      auth = baseUrl._auth;
      var hi = input.indexOf('#');
      if (hi >= 0) { hash = input.slice(hi); input = input.slice(0, hi); }
      if (input.charAt(0) === '?') {
        query = input;
        path = baseUrl.pathname;
      } else {
        var qi = input.indexOf('?');
        if (qi >= 0) { query = input.slice(qi); input = input.slice(0, qi); }
        if (input === '') {
          path = baseUrl.pathname;
          if (!query) query = baseUrl.searchParams.toString() ? '?' + baseUrl.searchParams.toString() : '';
        } else if (input.charAt(0) === '/') {
          if (input.charAt(1) === '/') {
            var rest = input.slice(2);
            var slash = rest.indexOf('/');
            auth = slash < 0 ? rest : rest.slice(0, slash);
            path = slash < 0 ? '/' : rest.slice(slash);
          } else {
            path = input;
          }
        } else {
          var basePath = baseUrl.pathname || '/';
          path = basePath.slice(0, basePath.lastIndexOf('/') + 1) + input;
        }
      }
    }
  }
  this.protocol = scheme;
  this._auth = auth;
  var hasAuth = auth !== null;
  var authText = hasAuth ? String(auth || '') : '';
  var at = authText.lastIndexOf('@');
  this.username = '';
  this.password = '';
  if (at >= 0) {
    var userInfo = authText.slice(0, at);
    authText = authText.slice(at + 1);
    var colon = userInfo.indexOf(':');
    this.username = colon < 0 ? userInfo : userInfo.slice(0, colon);
    this.password = colon < 0 ? '' : userInfo.slice(colon + 1);
  }
  this.host = authText.toLowerCase();
  var hm = /^([^:]*)(?::(\d*))?$/.exec(this.host);
  this.hostname = hm ? hm[1] : this.host;
  this.port = hm && hm[2] ? hm[2] : '';
  this.pathname = hasAuth || this.host
    ? __normalizeUrlPath(path || '/')
    : (path || '');
  this.hash = hash || '';
  var q = query || '';
  if (q.charAt(0) === '?') q = q.slice(1);
  this.searchParams = new __URLSearchParams(q);
  this.origin = (this.protocol === 'http:' || this.protocol === 'https:') && this.host
    ? this.protocol + '//' + this.host
    : 'null';
  this._hasAuth = hasAuth;
}
Object.defineProperty(__URL.prototype, 'search', {
  get: function () {
    var s = this.searchParams.toString();
    return s ? '?' + s : '';
  },
  set: function (value) {
    var s = String(value === undefined || value === null ? '' : value);
    if (s.charAt(0) === '?') s = s.slice(1);
    this.searchParams = new __URLSearchParams(s);
  },
});
Object.defineProperty(__URL.prototype, 'href', {
  get: function () {
    var auth = this._hasAuth ? '//' + this.host : '';
    return this.protocol + auth + this.pathname + this.search + this.hash;
  },
});
__URL.prototype.toString = function () { return this.href; };
__URL.prototype.toJSON = function () { return this.href; };

globalThis.URL = __URL;
globalThis.URLSearchParams = __URLSearchParams;

// Minimal FormData — QuickJS ships none. Madara-template novel plugins (WBNovel
// & co.) do `new FormData()` in parseNovel to POST the chapter list to
// wp-admin/admin-ajax.php; without it they throw "'FormData' is not defined"
// the moment you OPEN a novel (the list browses fine, the novel won't read).
// We just hold the appended fields; __rawFetch serialises them below.
function __FormData() { this.__fd = []; }
__FormData.prototype.append = function (k, v) { this.__fd.push([String(k), String(v)]); };
__FormData.prototype.set = function (k, v) {
  for (var i = 0; i < this.__fd.length; i++) {
    if (this.__fd[i][0] === String(k)) { this.__fd[i][1] = String(v); return; }
  }
  this.append(k, v);
};
__FormData.prototype.get = function (k) {
  for (var i = 0; i < this.__fd.length; i++) if (this.__fd[i][0] === String(k)) return this.__fd[i][1];
  return null;
};
__FormData.prototype.has = function (k) { return this.get(k) !== null; };
__FormData.prototype.delete = function (k) {
  this.__fd = this.__fd.filter(function (e) { return e[0] !== String(k); });
};
globalThis.FormData = __FormData;

// A couple of plugins (ixdzs8, rainofsnow) call the bare global fetch()
// instead of importing @libs/fetch. QuickJS has no fetch, so they'd throw
// mid-call; point it at the same bridge.
if (!globalThis.fetch) globalThis.fetch = function (url, init) { return fetchApi(url, init); };

// Minimal Headers — QuickJS ships none either (the runtime is built with
// xhr: false, which skips flutter_js's fetch polyfill). The mtlnovel family
// builds its request headers with `new Headers()` on every call, and readfrom
// does it in its constructor, so without this they throw "Headers is not
// defined" before a single request. Names match case-insensitively, but the
// spelling the plugin used is what goes out, so a plugin's 'User-Agent'
// replaces the default one instead of riding next to it.
function __Headers(init) {
  this.__h = {};
  if (!init) return;
  var self = this;
  if (init instanceof __Headers) {
    for (var n in init.__h) this.__h[n] = [init.__h[n][0], init.__h[n][1]];
  } else if (Array.isArray(init)) {
    init.forEach(function (e) { self.append(e[0], e[1]); });
  } else {
    for (var k in init) {
      if (Object.prototype.hasOwnProperty.call(init, k)) this.append(k, init[k]);
    }
  }
}
__Headers.prototype.append = function (k, v) {
  var n = String(k).toLowerCase();
  var e = this.__h[n];
  this.__h[n] = e ? [e[0], e[1] + ', ' + String(v)] : [String(k), String(v)];
};
__Headers.prototype.set = function (k, v) {
  this.__h[String(k).toLowerCase()] = [String(k), String(v)];
};
__Headers.prototype.get = function (k) {
  var e = this.__h[String(k).toLowerCase()];
  return e ? e[1] : null;
};
__Headers.prototype.has = function (k) {
  return Object.prototype.hasOwnProperty.call(this.__h, String(k).toLowerCase());
};
__Headers.prototype.delete = function (k) { delete this.__h[String(k).toLowerCase()]; };
__Headers.prototype.forEach = function (cb, thisArg) {
  for (var n in this.__h) cb.call(thisArg, this.__h[n][1], n, this);
};
globalThis.Headers = __Headers;

function __flattenHeaders(headers) {
  var flat = {};
  if (!headers) return flat;
  if (headers instanceof __Headers) {
    for (var hn in headers.__h) flat[headers.__h[hn][0]] = headers.__h[hn][1];
  } else if (Array.isArray(headers)) {
    headers.forEach(function (e) { flat[String(e[0])] = String(e[1]); });
  } else if (typeof headers === 'object') {
    for (var k in headers) {
      if (Object.prototype.hasOwnProperty.call(headers, k)) flat[String(k)] = String(headers[k]);
    }
  }
  return flat;
}

function __hasHeader(headers, name) {
  var want = String(name).toLowerCase();
  for (var k in headers) {
    if (Object.prototype.hasOwnProperty.call(headers, k) && String(k).toLowerCase() === want) {
      return true;
    }
  }
  return false;
}

function __rawFetch(url, init) {
  init = init || {};
  var signal = init.signal || null;
  // Copy only JSON-safe request fields; `signal` stays local (it is a live
  // object, and aborting is handled by the listener below).
  var out = {};
  for (var ik in init) {
    if (!Object.prototype.hasOwnProperty.call(init, ik) || ik === 'signal') continue;
    out[ik] = init[ik];
  }
  // A Headers object would cross the JSON outbox as {} and the request would
  // go out without any of them — flatten it to the plain map Dart reads.
  if (out.headers !== undefined) out.headers = __flattenHeaders(out.headers);
  // A FormData body can't cross the JSON outbox — serialise it to
  // x-www-form-urlencoded (WordPress admin-ajax reads $_POST identically to a
  // multipart post for these plain string fields).
  if (out.body instanceof __FormData) {
    var parts = [];
    var fd = out.body.__fd;
    for (var i = 0; i < fd.length; i++) {
      parts.push(encodeURIComponent(fd[i][0]) + '=' + encodeURIComponent(fd[i][1]));
    }
    out.headers = out.headers || {};
    if (!__hasHeader(out.headers, 'Content-Type')) {
      out.headers['Content-Type'] = 'application/x-www-form-urlencoded';
    }
    out.method = out.method || 'POST';
    out.body = parts.join('&');
  } else if (
    out.body != null &&
    typeof URLSearchParams !== 'undefined' &&
    out.body instanceof URLSearchParams
  ) {
    out.headers = out.headers || {};
    if (!__hasHeader(out.headers, 'Content-Type')) {
      out.headers['Content-Type'] = 'application/x-www-form-urlencoded;charset=UTF-8';
    }
    out.body = out.body.toString();
  } else if (out.body != null && typeof out.body !== 'string') {
    if (typeof Uint8Array !== 'undefined' && out.body instanceof Uint8Array) {
      out.body = new TextDecoder().decode(out.body);
    } else if (typeof out.body === 'object') {
      try { out.body = JSON.stringify(out.body); } catch (e) { out.body = String(out.body); }
    } else {
      out.body = String(out.body);
    }
  }
  return new Promise(function (resolve, reject) {
    if (signal && signal.aborted) {
      reject(signal.reason || __abortError());
      return;
    }
    var id = ++globalThis.__fetchSeq;
    globalThis.__pendingFetch[id] = { resolve: resolve, reject: reject };
    if (signal && typeof signal.addEventListener === 'function') {
      signal.addEventListener('abort', function () {
        var p = globalThis.__pendingFetch[id];
        if (!p) return;
        delete globalThis.__pendingFetch[id];
        p.reject(signal.reason || __abortError());
      });
    }
    globalThis.__outbox.push({ id: id, url: String(url), init: out });
  });
}
// Response headers, for the seven plugins that read one.
function __headers(raw) {
  return new __Headers(raw);
}

function __makeResponse(url, r) {
  var body = r.body === undefined || r.body === null ? '' : String(r.body);
  var status = typeof r.status === 'number' ? r.status : 0;
  var finalUrl = r.url || String(url);
  function arrayBuffer() {
    var bytes = new TextEncoder().encode(body);
    return Promise.resolve(
      bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength)
    );
  }
  var resp = {
    ok: status >= 200 && status < 300,
    status: status,
    statusText: r.statusText || '',
    url: finalUrl,
    headers: __headers(r.headers || {}),
    text: function () { return Promise.resolve(body); },
    json: function () {
      return Promise.resolve().then(function () { return JSON.parse(body); });
    },
    arrayBuffer: arrayBuffer,
    // Plugins that download covers probe blob() before falling back to the
    // plain URL. QuickJS has no FileReader, which those plugins already guard
    // for, so the payload is only exposed in text/ArrayBuffer form.
    blob: function () {
      return Promise.resolve({
        type: resp.headers.get('content-type') || 'application/octet-stream',
        size: body.length,
        text: resp.text,
        arrayBuffer: arrayBuffer,
      });
    },
    clone: function () { return __makeResponse(url, r); },
  };
  return resp;
}

function fetchApi(url, init) {
  init = init || {};
  var signal = init.signal || null;
  if (signal && signal.aborted) {
    return Promise.reject(signal.reason || __abortError());
  }
  return __rawFetch(url, init).then(function (r) {
    return __makeResponse(url, r);
  });
}

// LNReader's fetchText: the body as a string, or '' when the request fails or
// the status isn't 2xx — that is the contract kakuyomu, lnori, linovelib and
// the other plugins that call it are written against. The optional encoding
// argument is ignored because the body reaches us already decoded by Dart.
function fetchText(url, init) {
  return fetchApi(url, init).then(
    function (r) { return r.ok ? r.text() : ''; },
    function () { return ''; }
  );
}

// ── @libs + node-module shims LNReader plugins require() ─────────────────────

// Defined once and handed out under every name LNReader exposes them by:
// the older '@libs/novelStatus' + '@libs/defaultCover', and the newer
// '@/types/constants' that re-exports both. Newer plugins (Novel Fire,
// Novel Phoenix) import the latter, and an unknown module name throws at
// LOAD time — before a single request — which surfaces as the misleading
// "source isn't responding".
var __NOVEL_STATUS = {
  Unknown: 'Unknown', Ongoing: 'Ongoing', Completed: 'Completed',
  Licensed: 'Licensed', PublishingFinished: 'Publishing Finished',
  Cancelled: 'Cancelled', OnHiatus: 'On Hiatus',
  STUB: 'STUB', Inactive: 'Inactive',
};
var __DEFAULT_COVER = 'https://placehold.co/300x400';

// Filter type markers. Plugins put these in their filter definitions
// (`type: FilterTypes.Picker`) and compare against them; LNReader's filter
// UI is not rendered here, so unique stable markers are all that is needed.
var __FILTER_TYPES = {
  Picker: 'Picker',
  CheckboxGroup: 'CheckboxGroup',
  TextInput: 'TextInput',
  ExcludableCheckboxGroup: 'ExcludableCheckboxGroup',
  Switch: 'Switch',
  MultiText: 'MultiText',
};

// @libs/pluginError — same public surface newer LNReader plugins bundle as a
// fallback (`require('@libs/pluginError') || localHelper`). Returning the real
// helpers keeps both styles working and gives plugins readable failure
// messages for captcha/Cloudflare/404 pages.
var __pluginError = (function () {
  var mod = {};
  var PluginError = {
    Captcha: 'Captcha error, please open in webview',
    Cloudflare: 'Cloudflare is blocking requests. Try again later.',
    RateLimited: 'Too many requests (429). Please try again later.',
    NotFound: 'Content not found (404), it may have been removed from this source.',
    NovelNotFound: 'Novel not found (404), it may have been removed from this source.',
    ChapterNotFound: 'Chapter not found (404), it may have been removed from this source.',
    AuthRequired: 'Authentication required. Please log in via WebView.',
    EmptyContent: 'No readable content was found.',
    InvalidResponse: 'Invalid response from source.',
    NetworkError: 'Could not reach site, please try to open in webview.',
  };
  var allCodes = Object.keys(PluginError).map(function (k) { return PluginError[k]; });
  var statusMap = {
    401: PluginError.AuthRequired,
    403: PluginError.Cloudflare,
    404: PluginError.NotFound,
    429: PluginError.RateLimited,
    503: PluginError.Cloudflare,
  };
  var challengeTitles = [
    'bot verification',
    'you are being redirected...',
    'un instant...',
    'one moment...',
    'just a moment...',
    'redirecting...',
    'attention required! | cloudflare',
  ];
  var storeUrl = /^https?:\/\/(?:play\.google\.com|apps\.apple\.com)(?:[/?#]|$)/i;
  function isStoreRedirect(u) { return Boolean(u && storeUrl.test(String(u))); }
  function siteKey(u) {
    var m = String(u || '').match(/^https?:\/\/([^/?#]+)/i);
    var host = (m ? m[1] : '').toLowerCase().replace(/^www\./, '');
    if (!host) return '';
    var parts = host.split('.');
    if (parts.length > 1) parts.pop();
    return parts.join('.');
  }
  function createPluginError(code, opts) {
    opts = opts || {};
    var err = new Error(opts.message || code);
    err.name = 'PluginError';
    err.code = code;
    if (opts.status !== undefined) err.status = opts.status;
    if (opts.url) err.url = opts.url;
    return err;
  }
  function httpError(status, message, url) {
    var mapped = statusMap[status] !== undefined ? statusMap[status] : PluginError.NetworkError;
    var fallback = mapped === PluginError.NetworkError && status
      ? 'Could not reach site (' + status + '), please try to open in webview.'
      : mapped;
    return createPluginError(mapped, {
      status: status,
      message: message || fallback,
      url: url,
    });
  }
  function isChallengeHtml(html, requestedUrl, finalUrl) {
    if (isStoreRedirect(finalUrl)) return false;
    if (requestedUrl && finalUrl) {
      var a = siteKey(requestedUrl);
      var b = siteKey(finalUrl);
      if (a && b && a !== b) return true;
    }
    var m = String(html || '').match(/<title[^>]*>([^<]*)<\/title>/i);
    var title = m ? m[1].trim().toLowerCase() : '';
    if (!title) return false;
    return challengeTitles.indexOf(title) !== -1 || /\bcloudflare\b/i.test(title);
  }
  function checkResponse(response, opts) {
    opts = opts || {};
    if (response.ok) return response;
    if (opts.search && response.status === 404) return response;
    if (response.status === 404 && opts.notFoundCode) {
      throw createPluginError(opts.notFoundCode, {
        status: response.status,
        message: opts.message,
        url: response.url || undefined,
      });
    }
    throw httpError(response.status, opts.message, response.url || undefined);
  }
  function assertNoChallenge(html, requestedUrl, finalUrl, message) {
    if (isStoreRedirect(finalUrl)) {
      throw createPluginError(PluginError.InvalidResponse, {
        message: message ||
          'Site redirected to an app store; content is unavailable on the web.',
        url: finalUrl,
      });
    }
    if (isChallengeHtml(html, requestedUrl, finalUrl)) {
      throw createPluginError(PluginError.Captcha, {
        status: 403,
        message: message,
        url: finalUrl || requestedUrl,
      });
    }
  }
  function isPluginError(err) {
    if (!(err instanceof Error)) return false;
    var code = err.code;
    return typeof code === 'string' && allCodes.indexOf(code) !== -1;
  }
  mod.PluginError = PluginError;
  mod.NovelStatus = __NOVEL_STATUS;
  mod.createPluginError = createPluginError;
  mod.httpError = httpError;
  mod.checkResponse = checkResponse;
  mod.isChallengeHtml = isChallengeHtml;
  mod.assertNoChallenge = assertNoChallenge;
  mod.isPluginError = isPluginError;
  return mod;
})();

// A storage object with LNReader's shape. In-memory only and NOT persisted
// across runs — enough for plugins that cache an id mid-session, not enough
// for anything that expects it to survive a restart.
function __memStore() {
  var data = {};
  return {
    get: function (k) { return data[k]; },
    set: function (k, v) { data[k] = v; },
    delete: function (k) { delete data[k]; },
    clearAll: function () { data = {}; },
    getAllKeys: function () { return Object.keys(data); },
  };
}

function __require(name) {
  switch (name) {
    case 'cheerio': return globalThis.__cheerio;
    case 'htmlparser2': return globalThis.__htmlparser2;
    // dayjs (pre-extended with customParseFormat/relativeTime/utc in the bundle).
    // Madara-template plugins (e.g. WBNovel) require('dayjs') at load time; without
    // it they throw 'unknown module: dayjs' before any fetch → "isn't responding".
    case 'dayjs': return globalThis.__dayjs;
    case '@libs/fetch': return { fetchApi: fetchApi, fetchText: fetchText, fetchFile: fetchApi };
    case '@libs/novelStatus': return { NovelStatus: __NOVEL_STATUS };
    case '@libs/isAbsoluteUrl': return { isUrlAbsolute: function (u) { return /^https?:\/\//.test(u); } };
    case '@libs/defaultCover': return { defaultCover: __DEFAULT_COVER };
    // Newer path that re-exports both of the above.
    case '@/types/constants':
      return { NovelStatus: __NOVEL_STATUS, defaultCover: __DEFAULT_COVER };
    // AES-GCM, from the same @noble/ciphers the real LNReader uses (bundled
    // as __aesGcm). WTR-LAB decrypts its chapter payloads with it.
    case '@libs/aes': return { gcm: globalThis.__aesGcm };
    case '@libs/pluginError': return __pluginError;
    // All three are no-op stores (nothing persists), but they must at least
    // carry the get/set shape: RLIB calls localStorage.get() at LOAD time and
    // died on a bare {}.
    case '@libs/storage': return {
      storage: __memStore(), localStorage: __memStore(), sessionStorage: __memStore(),
    };
    case '@libs/filterInputs': return { FilterTypes: __FILTER_TYPES };
    default: throw new Error('unknown module: ' + name);
  }
}

globalThis.__lnplugins = globalThis.__lnplugins || {};

// Loads a CommonJS plugin source, stores the instance in __lnplugins[id],
// returns its `name` (or throws if it has no default export).
globalThis.__loadPlugin = function (id, src) {
  var module = { exports: {} };
  var fn = new Function('module', 'exports', 'require', src);
  fn(module, module.exports, __require);
  var plugin = module.exports.default;
  if (!plugin) throw new Error('NO_DEFAULT_EXPORT');
  globalThis.__lnplugins[id] = plugin;
  return plugin.name || id;
};

// Invokes plugin[method](...args) and resolves to a JSON string of the
// result (JSON.stringify(null) for undefined, so the Dart side always gets
// valid JSON to decode).
globalThis.__callPlugin = function (pluginId, method, argsJson) {
  var plugin = globalThis.__lnplugins[pluginId];
  if (!plugin) return Promise.reject(new Error('unknown plugin: ' + pluginId));
  var fn = plugin[method];
  if (typeof fn !== 'function') return Promise.reject(new Error('unknown method: ' + method));
  var args = JSON.parse(argsJson);
  return Promise.resolve(fn.apply(plugin, args)).then(function (r) {
    return JSON.stringify(r === undefined ? null : r);
  });
};

// Evicts a loaded plugin so a later __loadPlugin() with different source
// isn't shadowed by the old instance.
globalThis.__unloadPlugin = function (id) {
  if (globalThis.__lnplugins) delete globalThis.__lnplugins[id];
};

// Plugin metadata for the Dart side (default filters, site, etc).
globalThis.__pluginInfo = function (pluginId) {
  var plugin = globalThis.__lnplugins[pluginId];
  if (!plugin) throw new Error('unknown plugin: ' + pluginId);
  return JSON.stringify({
    name: plugin.name,
    site: plugin.site,
    version: plugin.version,
    filters: plugin.filters,
  });
};
