// The regional view over the Dashboard's map (issue #19). The Dashboard's map is an <img> fitted in
// its grid cell (object-fit: contain, at the top center), so the picture is smaller than its
// element; and the image's own shape sets the heights of the grid's rows, so the image and its
// rules are not to be touched. This script keeps one box, .map-fit, on the rectangle the picture
// takes inside the element: the region's overlay (www/region.js), the numbers of its graticule and
// the region's count box live in that box and so share the picture's coordinates, as they share
// the image's on the Data Export page, where the wrapper has the image's shape.
// The picture's shape comes from the wrapper (data-w and data-h, the style's size of the main
// panel), not from the image, which is a 1 by 1 placeholder before its first month and for a month
// the product lacks. The box also carries --map-px, the size on the screen of one pixel of the
// picture: text laid over the map takes its size from it, and so keeps the size of the text in
// the picture at every size of the window.
// The count box of a region (step 3). The picture carries the count box of the whole domain. With
// a region chosen, a "portal-count" message (R/region_view.R, count_box_message()) gives the lines
// of the region's box for the month shown, and where the picture's own box and its lines are, in
// fractions and in pixels of the picture: the region's box is laid over the picture's, white, with
// its lines where the picture's lines stand, in the picture's text size, under a heading that
// names the region. A message without lines hides it. The server decides what the box says; this
// script only writes it.
// The script sends nothing to the server and sets no input.
(function () {
  Shiny.addCustomMessageHandler("portal-count", function (msg) {
    var el = document.getElementById(msg.id);
    if (!el) return;
    if (!msg.show) { el.hidden = true; return; }
    function pct(v) { return (v * 100).toFixed(4) + "%"; }
    el.style.left = pct(msg.left); el.style.top = pct(msg.top);
    el.style.minWidth = pct(msg.width); el.style.minHeight = pct(msg.height);
    // lengths in pixels of the picture: the stylesheet turns them into pixels of the screen with --map-px
    el.style.setProperty("--count-font", msg.font); el.style.setProperty("--count-pitch", msg.pitch);
    el.style.setProperty("--count-pad-left", msg.pad_left); el.style.setProperty("--count-pad-top", msg.pad_top);
    var lines = [].concat(msg.lines);
    while (el.childNodes.length > lines.length) el.removeChild(el.lastChild);
    for (var i = 0; i < lines.length; i++) {
      var line = el.childNodes[i] || el.appendChild(document.createElement("div"));
      line.className = i === 0 ? "map-count-head" : "map-count-line";
      if (line.textContent !== lines[i]) line.textContent = lines[i];
    }
    el.hidden = false;
  });
  function fit(wrap) {
    var img = wrap.querySelector("img"), box = wrap.querySelector(".map-fit");
    var W = Number(wrap.dataset.w), H = Number(wrap.dataset.h);
    if (!img || !box || !(W > 0 && H > 0)) return;
    var r = img.getBoundingClientRect(), o = wrap.getBoundingClientRect();
    if (!(r.width > 0 && r.height > 0)) return;   // the page does not show: the box keeps its place until it does
    // the arithmetic of object-fit: contain, with the image's own object-position (painted() of www/hover.js)
    var s = Math.min(r.width / W, r.height / H), w = W * s, h = H * s;
    var pos = (getComputedStyle(img).objectPosition || "50% 50%").split(/\s+/);
    var px = parseFloat(pos[0]) / 100, py = pos.length > 1 ? parseFloat(pos[1]) / 100 : 0.5;
    if (!isFinite(px)) px = 0.5;
    if (!isFinite(py)) py = 0.5;
    box.style.left = (r.left - o.left + px * (r.width - w)) + "px";
    box.style.top = (r.top - o.top + py * (r.height - h)) + "px";
    box.style.width = w + "px";
    box.style.height = h + "px";
    box.style.setProperty("--map-px", s + "px");
  }
  function maps() { return document.querySelectorAll(".data-map[data-w]"); }
  function all() { var m = maps(); for (var i = 0; i < m.length; i++) fit(m[i]); }
  function start() {
    var m = maps();
    if (window.ResizeObserver) {
      // the cell changes with the window, the sidebar and the page shown; the image with the cell
      var watch = new ResizeObserver(function (entries) {
        for (var i = 0; i < entries.length; i++) { var w = entries[i].target.closest(".data-map[data-w]"); if (w) fit(w); }
      });
      for (var i = 0; i < m.length; i++) { watch.observe(m[i]); var img = m[i].querySelector("img"); if (img) watch.observe(img); }
    }
    window.addEventListener("resize", all);
    all();
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start); else start();
  window.PortalFit = { all: all };   // for a browser check
})();
