// The hover tips. Over the main map the tip gives the value of the cell under the pointer in its
// units and the place of the pointer ("584,321 cells/L | 27.40 °N, 82.91 °W"), the off-domain
// text for land and the no-data water ("Land / NA | 28.00 °N, 81.50 °W"), nothing outside the
// map itself. Over the series plot it names the month under the pointer
// and its value of the metric shown ("2005-08 | 86,800,000 cells/L"). One tip element follows the
// pointer; it is redrawn in place when the data under a still pointer change (a playing month, a new
// metric). Everything is computed in the browser from what the messages left on the elements
// (www/panels.js): the map's grid, plot region and words (_grid), the month's values (_vals), the
// series tips (_tips) and the series geometry (data-x0, data-x1, data-n, read by series.js's index).
(function () {
  var tip = null, last = null;   // last: the hover element under the pointer and the pointer's position, tip shown or not
  function el() {
    if (!tip) { tip = document.createElement("div"); tip.className = "portal-tip"; tip.style.display = "none"; document.body.appendChild(tip); }
    return tip;
  }
  function hide() { if (tip) tip.style.display = "none"; }
  function leave() { hide(); last = null; }
  function show(text, x, y) {
    var t = el();
    t.textContent = text;
    t.style.display = "block";
    var w = t.offsetWidth, h = t.offsetHeight, left = x + 14, top = y + 18;
    if (left + w > window.innerWidth - 6) left = x - 10 - w;
    if (top + h > window.innerHeight - 6) top = y - 12 - h;
    t.style.left = Math.max(0, left) + "px";
    t.style.top = Math.max(0, top) + "px";
  }
  // 584,321 for the values of the maps; three significant figures below a thousand (a product with small units)
  function fmt(v) { return (Math.abs(v) >= 1000 ? Math.round(v) : Number(v.toPrecision(3))).toLocaleString("en-US"); }
  // 27.40 °N, 82.91 °W: a latitude or a longitude without its sign, with the letter of its side
  function degrees(v, plus, minus) { return Math.abs(v).toFixed(2) + " °" + (v < 0 ? minus : plus); }
  // the rectangle an <img> with object-fit: contain paints inside its box (object-position in percent)
  function painted(img) {
    var r = img.getBoundingClientRect(), nw = img.naturalWidth, nh = img.naturalHeight;
    if (!(nw > 0 && nh > 0 && r.width > 0 && r.height > 0)) return null;
    var s = Math.min(r.width / nw, r.height / nh), w = nw * s, h = nh * s;
    var pos = (getComputedStyle(img).objectPosition || "50% 50%").split(/\s+/);
    var px = parseFloat(pos[0]) / 100, py = pos.length > 1 ? parseFloat(pos[1]) / 100 : 0.5;
    if (!isFinite(px)) px = 0.5;
    if (!isFinite(py)) py = 0.5;
    return { left: r.left + px * (r.width - w), top: r.top + py * (r.height - h), width: w, height: h };
  }
  // the pointer on the map: image fraction -> plot region -> longitude and latitude -> the cell (R/geometry.R cell_at)
  function mapTip(img, x, y) {
    var g = img._grid, d = painted(img);
    if (!g || !d) return null;
    var fx = (x - d.left) / d.width, fy = 1 - (y - d.top) / d.height;
    if (fx < 0 || fx > 1 || fy < 0 || fy > 1) return null;
    var lon = g.usr[0] + (fx - g.plt[0]) / (g.plt[1] - g.plt[0]) * (g.usr[1] - g.usr[0]);
    var lat = g.usr[2] + (fy - g.plt[2]) / (g.plt[3] - g.plt[2]) * (g.usr[3] - g.usr[2]);
    var e = g.extent;
    if (lon < e[0] || lon >= e[1] || lat < e[2] || lat >= e[3]) return null;
    var col = Math.floor((lon - e[0]) / ((e[1] - e[0]) / g.ncols)) + 1, rowS = Math.floor((lat - e[2]) / ((e[3] - e[2]) / g.nrows)) + 1;
    var cell = (g.nrows - rowS) * g.ncols + col;
    // the value of the cell, then the place under the pointer itself: the latitude, then the longitude, in
    // decimal degrees to two decimals, each with its hemisphere's letter (Holden, 29 Nov 2026)
    var place = " | " + degrees(lat, "N", "S") + ", " + degrees(lon, "E", "W");
    if (g.domain.charAt(cell - 1) !== "1") return g.na + place;
    var v = img._vals ? img._vals.get(cell) : undefined;
    return fmt(v === undefined ? 0 : v) + " " + g.units + place;
  }
  function seriesTip(wrap, x) {
    var tips = wrap._tips, at = window.portalSeriesIndexAt;
    if (!tips || !at) return null;
    var i = at(wrap, x);
    return i === null || !tips[i - 1] ? null : tips[i - 1];
  }
  function tipFor(target, x, y) {
    if (!target || !target.closest) return null;
    var img = target.closest(".panel-main");
    if (img) return { el: img, text: mapTip(img, x, y) };
    var wrap = target.closest(".series-wrap");
    if (wrap) return { el: wrap, text: seriesTip(wrap, x) };
    return null;
  }
  function update(target, x, y) {
    var r = tipFor(target, x, y);
    if (!r) { leave(); return; }
    last = { el: r.el, x: x, y: y };   // kept while the pointer is on a hover element, so data arriving later can draw the tip
    if (r.text === null) hide(); else show(r.text, x, y);
  }
  document.addEventListener("mousemove", function (e) { update(e.target, e.clientX, e.clientY); });
  document.addEventListener("mouseleave", leave);
  window.addEventListener("blur", leave);
  window.PortalTip = {
    refresh: function () { if (last) update(last.el, last.x, last.y); },
    hide: leave,
    // a text of another script's at the pointer: the box under a drag on a map (www/draw.js)
    say: function (text, x, y) { last = null; show(text, x, y); }
  };
})();
