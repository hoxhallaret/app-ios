// JavaScript injected before the site's own scripts. It routes browser features
// to native iOS: copy, share sheet, save to Photos, haptics, location, compass, videos.
let bridgeJS = #"""
(function () {
  if (window.HX_APP) return;
  window.HX_APP = true;
  var post = function (m) { window.webkit.messageHandlers.hx.postMessage(m); };
  var SITE = 'https://hoxhallaret.github.io/';
  var fixUrl = function (s) { return String(s || '').replace(/hoxhallaret:\/\/app\/[^\s]*/g, SITE); };
  var toDataURL = function (b) { return new Promise(function (r) { var f = new FileReader(); f.onload = function () { r(f.result); }; f.readAsDataURL(b); }); };

  // no "install" buttons inside the real app
  document.documentElement.classList.add('in-app');
  var css = document.createElement('style');
  css.textContent = '[data-install]{display:none!important}';
  document.addEventListener('DOMContentLoaded', function () { document.head.appendChild(css); });

  try {
    Object.defineProperty(navigator, 'clipboard', { configurable: true, value: {
      writeText: function (t) { post({ t: 'copy', text: fixUrl(t) }); return Promise.resolve(); } } });
  } catch (e) {}

  navigator.share = function (d) {
    d = d || {};
    var m = { t: 'share', text: fixUrl([d.title, d.text, d.url].filter(Boolean).join('\n')) };
    if (d.files && d.files.length) return toDataURL(d.files[0]).then(function (u) { m.image = u; post(m); });
    post(m); return Promise.resolve();
  };
  navigator.canShare = function () { return true; };
  navigator.vibrate = function () { post({ t: 'vib' }); return true; };

  // saving a generated photo (<a download href="blob:...">) -> Photos
  var aClick = HTMLAnchorElement.prototype.click;
  HTMLAnchorElement.prototype.click = function () {
    if (this.download && /^(blob|data):/.test(this.href)) {
      fetch(this.href).then(function (r) { return r.blob(); }).then(toDataURL).then(function (u) { post({ t: 'save', image: u }); });
      return;
    }
    return aClick.call(this);
  };

  // videos open in the YouTube app (or Safari) instead of an embedded player
  document.addEventListener('click', function (e) {
    var b = e.target && e.target.closest && e.target.closest('[data-vid]');
    if (b && navigator.onLine) { e.stopImmediatePropagation(); e.preventDefault(); post({ t: 'video', id: b.dataset.vid }); }
    // offline: the site's own handler shows "Ligjëratat hapen me internet…"
  }, true);

  // location for the qibla
  var geoCb = null;
  try {
    Object.defineProperty(navigator, 'geolocation', { configurable: true, value: {
      getCurrentPosition: function (ok, err) { geoCb = { ok: ok, err: err }; post({ t: 'geo' }); },
      watchPosition: function () { return 0; }, clearWatch: function () {} } });
  } catch (e) {}
  window.__hxGeo = function (lat, lon, acc) {
    if (!geoCb) return; var c = geoCb; geoCb = null;
    c.ok({ coords: { latitude: lat, longitude: lon, accuracy: acc }, timestamp: Date.now() });
  };
  window.__hxGeoErr = function () { if (!geoCb) return; var c = geoCb; geoCb = null; if (c.err) c.err({ code: 1, message: 'denied' }); };

  // compass: native heading delivered as deviceorientation events
  if (!window.DeviceOrientationEvent) window.DeviceOrientationEvent = function () {};
  try {
    Object.defineProperty(window.DeviceOrientationEvent, 'requestPermission', { configurable: true,
      value: function () { post({ t: 'heading' }); return Promise.resolve('granted'); } });
  } catch (e) {}
  window.__hxHeading = function (h) {
    var e = new Event('deviceorientation');
    Object.defineProperty(e, 'webkitCompassHeading', { value: h });
    Object.defineProperty(e, 'alpha', { value: 360 - h });
    Object.defineProperty(e, 'absolute', { value: true });
    window.dispatchEvent(e);
  };

  // status bar colour follows the light / dark theme
  var sendTheme = function () {
    var t = document.documentElement.dataset.theme;
    var light = t ? t === 'light' : !matchMedia('(prefers-color-scheme: dark)').matches;
    post({ t: 'theme', light: light });
  };
  new MutationObserver(sendTheme).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
  document.addEventListener('DOMContentLoaded', sendTheme);
  matchMedia('(prefers-color-scheme: dark)').addEventListener('change', sendTheme);
})();
"""#
