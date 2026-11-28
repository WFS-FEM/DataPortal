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
// The script sends nothing to the server and takes no message from it.
(function () {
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
