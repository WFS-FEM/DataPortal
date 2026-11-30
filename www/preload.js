// Image preloading. "preload" carries the URLs of the months around the one shown (the next 24 and
// the previous 6): each is fetched once into the browser cache, so stepping and play never wait on
// the network. "preload_all" carries every URL of the record (site$preload_all, local use): it is
// walked in idle-time chunks after three seconds of quiet and stops on "preload_pause". The URLs
// carry the render key, so the browser cache is safe to keep.
(function () {
  var seen = new Set(), queue = [], walking = false, timer = null;
  var idle = window.requestIdleCallback || function (f) { setTimeout(function () { f({ timeRemaining: function () { return 10; } }); }, 50); };
  function load(u) { if (seen.has(u)) return; seen.add(u); var im = new Image(); im.src = u; }
  function walk(deadline) {
    var n = 0;
    while (walking && queue.length && n < 12 && deadline.timeRemaining() > 4) { load(queue.shift()); n++; }
    if (walking && queue.length) idle(walk);
  }
  $(document).on("shiny:connected", function () {
    Shiny.addCustomMessageHandler("preload", function (msg) { (msg.urls || []).forEach(load); });
    Shiny.addCustomMessageHandler("preload_all", function (msg) {
      queue = (msg.urls || []).filter(function (u) { return !seen.has(u); });
      clearTimeout(timer);
      timer = setTimeout(function () { walking = true; idle(walk); }, 3000);
    });
    Shiny.addCustomMessageHandler("preload_pause", function (msg) { walking = false; clearTimeout(timer); });   // Shiny requires exactly one argument
  });
})();
