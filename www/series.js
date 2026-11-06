// The series plot as a slider. A press on the plot picks the month under the pointer and a drag
// scrubs through the months; the red line follows the pointer at once and the index goes to the
// server as the module's "pick" input (at most ten times a second, the last position always sent),
// where the month control jumps to it. The geometry comes from the wrap's data attributes: x0 and x1, the
// positions of the first and last months' centers as fractions of the image width, and n, the
// number of months.
(function () {
  var dragging = null, lastSent = 0, lastIndex = null, pending = null, timer = null;
  function wrapOf(e) { return e.target && e.target.closest ? e.target.closest(".series-wrap") : null; }
  function indexAt(wrap, clientX) {
    var img = wrap.querySelector(".series-img");
    if (!img) return null;
    var r = img.getBoundingClientRect(), d = wrap.dataset, x0 = +d.x0, x1 = +d.x1, n = +d.n;
    if (!(r.width > 0) || !(x1 > x0) || !(n >= 1)) return null;
    var frac = (clientX - r.left) / r.width;
    var i = Math.round(1 + (frac - x0) / (x1 - x0) * (n - 1));
    return Math.max(1, Math.min(n, i));
  }
  function place(wrap, i) {
    var line = wrap.querySelector(".month-line"), d = wrap.dataset;
    if (line) line.style.left = (100 * (+d.x0 + (i - 1) / Math.max(1, +d.n - 1) * (+d.x1 - +d.x0))) + "%";
  }
  function send(wrap, i) {
    var name = wrap.dataset.input, now = Date.now();
    if (i === lastIndex && pending === null) return;   // the pointer has not moved to another month
    var fire = function (v) { lastSent = Date.now(); lastIndex = v; pending = null; Shiny.setInputValue(name, v, { priority: "event" }); };
    if (now - lastSent > 100) { fire(i); return; }
    pending = i;
    clearTimeout(timer);
    timer = setTimeout(function () { if (pending !== null) fire(pending); }, 110);
  }
  function pick(wrap, clientX) {
    var i = indexAt(wrap, clientX);
    if (i === null) return;
    place(wrap, i);
    send(wrap, i);
  }
  document.addEventListener("mousedown", function (e) {
    var w = wrapOf(e);
    if (!w || e.button !== 0) return;
    e.preventDefault();
    dragging = w;
    pick(w, e.clientX);
  });
  document.addEventListener("mousemove", function (e) { if (dragging) pick(dragging, e.clientX); });
  document.addEventListener("mouseup", function () { dragging = null; lastIndex = null; });
  document.addEventListener("touchstart", function (e) {
    var w = wrapOf(e);
    if (!w || !e.touches.length) return;
    dragging = w;
    pick(w, e.touches[0].clientX);
  }, { passive: true });
  document.addEventListener("touchmove", function (e) { if (dragging && e.touches.length) pick(dragging, e.touches[0].clientX); }, { passive: true });
  document.addEventListener("touchend", function () { dragging = null; });
  window.portalSeriesIndexAt = indexAt;   // the hover (hover.js) names the month under the pointer with the same arithmetic
})();
