// Drawing the box on the map of the Data Export page (issue #3, step 5). While "A bounding box" is
// chosen, a drag on the map, with a mouse, a finger or a pen, draws a rectangle of whole grid cells:
// it follows the pointer, snapped outward to the cells' edges. When the pointer is released the
// script writes the four fields of the box (west, east, south, north), to four decimals outward, and
// they report as typed numbers do. Nothing goes to the server while the pointer moves, and the
// server sets no input: drawing is another way of typing. The server answers the fields with the
// cells the box holds, and www/region.js draws them in place of the rectangle.
// The map's wrapper names the fields by the prefix of their ids (data-prefix, the module's
// namespace). The grid and the plot region of the image are those of the map's hover, kept on the
// image by www/panels.js (el._grid). A drag shorter than MIN pixels is a click and draws nothing;
// Escape, or a pointer the browser takes away, abandons a drag.
(function () {
  var NS = "http://www.w3.org/2000/svg", MIN = 4, EDGES = ["west", "east", "south", "north"];
  var drag = null;   // the drag under way: its wrapper, pointer, first corner, rectangle and box
  function wrapOf(t) { return t && t.closest ? t.closest(".data-map[data-prefix]") : null; }
  function field(wrap, k) { return document.getElementById(wrap.dataset.prefix + k); }
  function boxChosen(wrap) {
    var r = document.querySelector('input[name="' + wrap.dataset.prefix + 'region"]:checked');
    return !!r && r.value === "box";
  }
  // the map takes a drag only while a box is chosen: the class sets the cursor and keeps a finger's drag from scrolling the page
  function sync() {
    var maps = document.querySelectorAll(".data-map[data-prefix]");
    for (var i = 0; i < maps.length; i++) maps[i].classList.toggle("region-draw", boxChosen(maps[i]));
  }
  // the image's grid and the overlay's place in the window, or null while the map is not ready
  function geo(wrap) {
    var img = wrap.querySelector("img"), svg = wrap.querySelector(".region-overlay"), g = img ? img._grid : null;
    if (!g || !svg) return null;
    var r = svg.getBoundingClientRect();
    return r.width > 0 && r.height > 0 ? { g: g, r: r, svg: svg } : null;
  }
  // a place in the window as a longitude and a latitude; `inside` says whether it lies on the map itself
  function lonlat(G, x, y) {
    var g = G.g, r = G.r, fx = (x - r.left) / r.width, fy = 1 - (y - r.top) / r.height, e = g.extent;
    var lon = g.usr[0] + (fx - g.plt[0]) / (g.plt[1] - g.plt[0]) * (g.usr[1] - g.usr[0]);
    var lat = g.usr[2] + (fy - g.plt[2]) / (g.plt[3] - g.plt[2]) * (g.usr[3] - g.usr[2]);
    return { lon: Math.min(Math.max(lon, e[0]), e[1]), lat: Math.min(Math.max(lat, e[2]), e[3]),
             inside: lon >= g.usr[0] && lon <= g.usr[1] && lat >= g.usr[2] && lat <= g.usr[3] };
  }
  // the rectangle of whole cells around two corners: its edges are cell edges, computed from the
  // grid's extent with the multiplication before the division, as R/region.R computes a window's
  function snap(g, a, b) {
    var e = g.extent, dx = (e[1] - e[0]) / g.ncols, dy = (e[3] - e[2]) / g.nrows, tol = 1e-9;
    var c0 = Math.floor((Math.min(a.lon, b.lon) - e[0]) / dx + tol), c1 = Math.ceil((Math.max(a.lon, b.lon) - e[0]) / dx - tol);
    var r0 = Math.floor((Math.min(a.lat, b.lat) - e[2]) / dy + tol), r1 = Math.ceil((Math.max(a.lat, b.lat) - e[2]) / dy - tol);
    c0 = Math.max(0, Math.min(c0, g.ncols - 1)); c1 = Math.min(g.ncols, Math.max(c1, c0 + 1));
    r0 = Math.max(0, Math.min(r0, g.nrows - 1)); r1 = Math.min(g.nrows, Math.max(r1, r0 + 1));
    function X(k) { return e[0] + (k * (e[1] - e[0])) / g.ncols; }
    function Y(k) { return e[2] + (k * (e[3] - e[2])) / g.nrows; }
    return { west: X(c0), east: X(c1), south: Y(r0), north: Y(r1), ncols: c1 - c0, nrows: r1 - r0 };
  }
  // an edge as the number its field takes: four decimals, rounded outward, so the box as written
  // holds the rectangle of cells as drawn (an edge at -83.41666... reads -83.4167 as the west edge)
  function outward(v, up) { var k = v * 1e4; return (up ? Math.ceil(k - 1e-6) : Math.floor(k + 1e-6)) / 1e4; }
  function numbers(b) { return { west: outward(b.west, false), east: outward(b.east, true), south: outward(b.south, false), north: outward(b.north, true) }; }
  // the rectangle over the map, in fractions of the image as the overlay is
  function show(d, G, b) {
    var g = G.g;
    function fx(lon) { return g.plt[0] + (lon - g.usr[0]) / (g.usr[1] - g.usr[0]) * (g.plt[1] - g.plt[0]); }
    function fy(lat) { return 1 - (g.plt[2] + (lat - g.usr[2]) / (g.usr[3] - g.usr[2]) * (g.plt[3] - g.plt[2])); }
    if (!d.rect || d.rect.parentNode !== G.svg) { d.rect = document.createElementNS(NS, "rect"); d.rect.setAttribute("class", "region-drag"); G.svg.appendChild(d.rect); }
    d.rect.setAttribute("x", fx(b.west).toFixed(5)); d.rect.setAttribute("y", fy(b.north).toFixed(5));
    d.rect.setAttribute("width", (fx(b.east) - fx(b.west)).toFixed(5)); d.rect.setAttribute("height", (fy(b.south) - fy(b.north)).toFixed(5));
    var n = numbers(b), out = d.wrap.nextElementSibling;   // the box under the pointer in the readout's line, where the page has one
    if (out && out.classList.contains("region-readout")) {
      out.textContent = "West " + n.west + ", east " + n.east + ", south " + n.south + ", north " + n.north + " (" + b.ncols + " by " + b.nrows + " cells)";
      out.classList.add("region-reading");
    }
  }
  function drop(d) { if (d && d.rect && d.rect.parentNode) d.rect.parentNode.removeChild(d.rect); }
  // the four fields take the box: a field that holds the focus is left first, since such a field
  // reports when it is left; a field that already holds its number is not touched
  function write(wrap, b) {
    var n = numbers(b), changed = false;
    EDGES.forEach(function (k) {
      var el = field(wrap, k);
      if (!el) return;
      if (document.activeElement === el) el.blur();
      if (el.value !== "" && Number(el.value) === n[k]) return;
      el.value = String(n[k]); changed = true;
      el.dispatchEvent(new Event("change", { bubbles: true }));
    });
    wrap.dataset.drawn = EDGES.map(function (k) { return n[k]; }).join(",");   // the last box drawn (a browser check reads it)
    return changed;
  }
  function end() {
    var d = drag; drag = null;
    if (d) { try { d.wrap.releasePointerCapture(d.id); } catch (err) {} d.wrap.classList.remove("region-drawing"); }
    return d;
  }
  document.addEventListener("pointerdown", function (e) {
    var wrap = wrapOf(e.target);
    if (drag && e.pointerId === drag.id) drop(end());            // the same pointer pressed again: its last drag ended unseen
    if (!wrap || drag || (e.button !== undefined && e.button > 0) || !boxChosen(wrap)) return;
    var G = geo(wrap);
    if (!G) return;
    var a = lonlat(G, e.clientX, e.clientY);
    if (!a.inside) return;                                       // the title and the color scale are not the map
    drag = { wrap: wrap, id: e.pointerId, x0: e.clientX, y0: e.clientY, a: a, G: G, rect: null, box: null, moved: false };
    try { wrap.setPointerCapture(e.pointerId); } catch (err) {}  // the drag goes on when the pointer leaves the map
    wrap.classList.add("region-drawing");
    if (window.PortalTip) window.PortalTip.hide();               // the hover tip would cover the corner under the pointer
    e.preventDefault();
  });
  window.addEventListener("pointermove", function (e) {
    var d = drag;
    if (!d || e.pointerId !== d.id) return;
    if (!d.moved && Math.abs(e.clientX - d.x0) < MIN && Math.abs(e.clientY - d.y0) < MIN) return;
    var G = geo(d.wrap) || d.G;                                  // measured again: the page may have scrolled
    d.moved = true; d.box = snap(G.g, d.a, lonlat(G, e.clientX, e.clientY));
    show(d, G, d.box);
    e.preventDefault();
  });
  window.addEventListener("pointerup", function (e) {
    if (!drag || e.pointerId !== drag.id) return;
    var d = end();
    if (!d.moved || !d.box) { drop(d); return; }                 // a click: nothing changes
    if (write(d.wrap, d.box)) {                                  // the server's answer redraws the overlay and so removes the rectangle
      d.rect.setAttribute("class", "region-drag region-sent");
      setTimeout(function () { drop(d); }, 4000);                // or it goes by itself, should no answer come
    } else drop(d);                                              // the same box again: nothing to send
  });
  window.addEventListener("pointercancel", function (e) { if (drag && e.pointerId === drag.id) drop(end()); });
  window.addEventListener("blur", function () { if (drag) drop(end()); });   // the window left in the middle of a drag
  document.addEventListener("keydown", function (e) { if (drag && e.key === "Escape") drop(end()); });
  // while a drag is under way the browser does not start its own: no drag of the image, no selection of text
  document.addEventListener("dragstart", function (e) { if (wrapOf(e.target)) e.preventDefault(); });
  document.addEventListener("selectstart", function (e) { if (drag) e.preventDefault(); });
  // the hover tip stays away during a drag (www/hover.js listens on the document, after this listener of the capture phase)
  document.addEventListener("mousemove", function (e) { if (drag) e.stopPropagation(); }, true);
  document.addEventListener("change", function (e) { if (e.target && e.target.name && /region$/.test(e.target.name)) sync(); });
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", sync); else sync();
  window.PortalDraw = { snap: snap, numbers: numbers, sync: sync };   // for a browser check
})();
