// Drawing a region on a map: the map of the Data Export page (issue #3, steps 5 and 6) and the
// Dashboard's (issue #19, step 2), which share the region and its inputs, in the sidebar. With a
// mouse, a finger or a pen (pointer events). What is drawn becomes inputs of the page, written here in the
// browser, which report as typed values do: nothing goes to the server while the pointer moves, the
// server sets no input, and it answers each stroke with the cells the region holds, which
// www/region.js draws in place of the stroke.
// A box (step 5). While "A bounding box" is chosen, a drag draws a rectangle of whole grid cells: it
// follows the pointer, snapped outward to the cells' edges, and at the release the script writes
// the four fields of the box (west, east, south, north), to four decimals outward. Drawing is
// another way of typing.
// A drawn region (step 6). While "A drawn region" is chosen, the region is a set of grid cells kept
// as the text of a field that is not shown, one character per cell in cell order ("1" for a cell of
// the region). Two tools change it, stroke by stroke: the lasso, an outline drawn around an area,
// takes the cells whose centers lie inside it (a click takes the cell under the pointer); the
// brush takes the cells it passes over, in a width of 1, 3 or 5 cells. A stroke adds its cells to
// the region or, with "Erase", takes them from it; the field is written once, at the end of the
// stroke. "Undo" puts back the region as it was before the last stroke, "Clear" empties it.
// A map's wrapper names the region's inputs by the prefix of their ids (data-prefix, the namespace
// of the region's module). Two maps that name the same inputs draw the same region: the pile that
// Undo takes from is kept on the field of the cells, not on a map, so Undo takes back the last
// stroke whichever map it was made on. The grid and the plot region of the image are those of the
// map's hover, kept on the image by www/panels.js (el._grid). A drag of a box shorter than MIN
// pixels is a click and draws nothing; Escape, a pointer the browser takes away and a window left
// in mid-stroke abandon a stroke.
// The keyboard: a choice of the region's block (the region, the tool, what a stroke does) made with
// a mouse or a finger does not keep the focus, and a choice that holds it is left when a stroke
// starts; else the arrow keys, which step the months (www/keys.js), would move among the choices.
// A choice reached with the keyboard keeps the focus, and its arrows.
(function () {
  var NS = "http://www.w3.org/2000/svg", MIN = 4, EDGES = ["west", "east", "south", "north"];
  var drag = null;   // the stroke under way: its wrapper, pointer, kind (box, lasso, brush), first place and shape
  function wrapOf(t) { return t && t.closest ? t.closest(".data-map[data-prefix]") : null; }
  function field(wrap, k) { return document.getElementById(wrap.dataset.prefix + k); }
  // the choice of a group of radio buttons of the page: the region (domain, box, cells), the tool, the stroke, the brush's width
  function choice(wrap, name) {
    var r = document.querySelector('input[name="' + wrap.dataset.prefix + name + '"]:checked');
    return r ? r.value : null;
  }
  function draws(wrap) { var c = choice(wrap, "region"); return c === "box" || c === "cells"; }
  // the map takes a stroke only while a box or a drawn region is chosen: the class sets the cursor and keeps a finger's drag from scrolling the page
  function sync() {
    var maps = document.querySelectorAll(".data-map[data-prefix]");
    for (var i = 0; i < maps.length; i++) maps[i].classList.toggle("region-draw", draws(maps[i]));
  }
  // the image's grid and the overlay's place in the window, or null while the map is not ready
  function geo(wrap) {
    var img = wrap.querySelector("img"), svg = wrap.querySelector(".region-overlay"), g = img ? img._grid : null;
    if (!g || !svg) return null;
    var r = svg.getBoundingClientRect();
    return r.width > 0 && r.height > 0 ? { g: g, r: r, svg: svg } : null;
  }
  // a place in the window as a longitude and a latitude, kept inside the grid; `inside` says whether it lies on the map itself
  function lonlat(G, x, y) {
    var g = G.g, r = G.r, fx = (x - r.left) / r.width, fy = 1 - (y - r.top) / r.height, e = g.extent;
    var lon = g.usr[0] + (fx - g.plt[0]) / (g.plt[1] - g.plt[0]) * (g.usr[1] - g.usr[0]);
    var lat = g.usr[2] + (fy - g.plt[2]) / (g.plt[3] - g.plt[2]) * (g.usr[3] - g.usr[2]);
    return { lon: Math.min(Math.max(lon, e[0]), e[1]), lat: Math.min(Math.max(lat, e[2]), e[3]),
             inside: lon >= g.usr[0] && lon <= g.usr[1] && lat >= g.usr[2] && lat <= g.usr[3] };
  }
  // a longitude and a latitude as fractions of the image, the units of the overlay
  function frac(g) {
    return { x: function (lon) { return g.plt[0] + (lon - g.usr[0]) / (g.usr[1] - g.usr[0]) * (g.plt[1] - g.plt[0]); },
             y: function (lat) { return 1 - (g.plt[2] + (lat - g.usr[2]) / (g.usr[3] - g.usr[2]) * (g.plt[3] - g.plt[2])); } };
  }
  function shape(d, G, tag, cls) {   // the stroke's shape in the overlay, made once
    if (!d.rect || d.rect.parentNode !== G.svg) { d.rect = document.createElementNS(NS, tag); d.rect.setAttribute("class", cls); G.svg.appendChild(d.rect); }
    return d.rect;
  }
  function drop(d) { if (d && d.rect && d.rect.parentNode) d.rect.parentNode.removeChild(d.rect); }
  // a stroke whose values were written: its shape stays, dashed, until the server's answer redraws the overlay, or goes by itself should no answer come
  function sent(d) { if (d.rect) { d.rect.setAttribute("class", d.rect.getAttribute("class") + " region-sent"); setTimeout(function () { drop(d); }, 4000); } }

  // ---- a box ----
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
  function showBox(d, G, b) {
    var f = frac(G.g), rect = shape(d, G, "rect", "region-drag");
    rect.setAttribute("x", f.x(b.west).toFixed(5)); rect.setAttribute("y", f.y(b.north).toFixed(5));
    rect.setAttribute("width", (f.x(b.east) - f.x(b.west)).toFixed(5)); rect.setAttribute("height", (f.y(b.south) - f.y(b.north)).toFixed(5));
    // the box under the pointer, in words: in the map's readout line (www/region.js) where it has one, else in the tip at the pointer (www/hover.js)
    var n = numbers(b), out = window.PortalRegion ? window.PortalRegion.readout(d.wrap) : null;
    var text = "West " + n.west + ", east " + n.east + ", south " + n.south + ", north " + n.north + " (" + b.ncols + " by " + b.nrows + " cells)";
    if (out) { out.textContent = text; out.classList.add("region-reading"); }
    else if (window.PortalTip && window.PortalTip.say) { window.PortalTip.say(text, d.px, d.py); d.tip = true; }
  }
  // the four fields take the box: a field that holds the focus is left first, since such a field
  // reports when it is left; a field that already holds its number is not touched
  function writeBox(wrap, b) {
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

  // ---- a drawn region ----
  // the region as the page holds it: the text of the field, or as many zeros as the grid has cells while the field is empty
  function maskOf(wrap, g) {
    var el = field(wrap, "cells"), v = el ? el.value : "", n = g.ncols * g.nrows;
    return v.length === n ? v : new Array(n + 1).join("0");
  }
  // the field takes a region and reports it; the region it held goes on the pile that Undo takes from,
  // which is the field's: every map that names the field shares it
  function setMask(el, mask, remember) {
    if (!el || el.value === mask) return false;
    if (remember !== false) { el._undo = el._undo || []; el._undo.push(el.value); if (el._undo.length > 100) el._undo.shift(); }
    el.value = mask;
    el.dispatchEvent(new Event("change", { bubbles: true }));
    return true;
  }
  // the cell under a place, as its column from the west and its row from the south, both from 0, and its position in the text (cell number - 1)
  function cellAt(g, p) {
    var e = g.extent, x = (p.lon - e[0]) / ((e[1] - e[0]) / g.ncols), y = (p.lat - e[2]) / ((e[3] - e[2]) / g.nrows);
    var col = Math.min(g.ncols - 1, Math.max(0, Math.floor(x))), row = Math.min(g.nrows - 1, Math.max(0, Math.floor(y)));
    return { col: col, row: row, x: x, y: y, i: (g.nrows - 1 - row) * g.ncols + col };
  }
  // the brush at a place: the cell under it and the cells whose centers lie within half the brush's width of it
  function dab(d, g, p) {
    var c = cellAt(g, p), r = d.width / 2, k = Math.ceil(r), e = g.extent, dx = (e[1] - e[0]) / g.ncols, dy = (e[3] - e[2]) / g.nrows, f = d.f;
    for (var row = Math.max(0, c.row - k); row <= Math.min(g.nrows - 1, c.row + k); row++) for (var col = Math.max(0, c.col - k); col <= Math.min(g.ncols - 1, c.col + k); col++) {
      var here = col === c.col && row === c.row, i = (g.nrows - 1 - row) * g.ncols + col;
      if (d.touched[i] || !(here || Math.sqrt(Math.pow(col + 0.5 - c.x, 2) + Math.pow(row + 0.5 - c.y, 2)) <= r)) continue;
      d.touched[i] = 1; d.count++;
      var x0 = f.x(e[0] + col * dx), x1 = f.x(e[0] + (col + 1) * dx), y0 = f.y(e[2] + (row + 1) * dy), y1 = f.y(e[2] + row * dy);
      d.d += "M" + x0.toFixed(5) + " " + y0.toFixed(5) + "H" + x1.toFixed(5) + "V" + y1.toFixed(5) + "H" + x0.toFixed(5) + "Z";
    }
  }
  // the brush from one place to the next, in steps of half a cell, so a fast stroke leaves no gap
  function paint(d, G, from, to) {
    var g = G.g, e = g.extent, dx = (e[1] - e[0]) / g.ncols, dy = (e[3] - e[2]) / g.nrows;
    var n = Math.max(1, Math.ceil(Math.max(Math.abs(to.lon - from.lon) / dx, Math.abs(to.lat - from.lat) / dy) * 2)), had = d.count;
    for (var s = 0; s <= n; s++) dab(d, g, { lon: from.lon + (to.lon - from.lon) * s / n, lat: from.lat + (to.lat - from.lat) * s / n });
    if (d.count !== had || !d.rect) shape(d, G, "path", d.erase ? "region-paint region-erase" : "region-paint").setAttribute("d", d.d);
  }
  // the lasso's outline so far
  function trace(d, G) {
    var f = d.f, pts = d.path.map(function (p) { return f.x(p.lon).toFixed(5) + "," + f.y(p.lat).toFixed(5); }).join(" ");
    shape(d, G, "polygon", d.erase ? "region-lasso region-erase" : "region-lasso").setAttribute("points", pts);
  }
  // the cells whose centers lie inside the lasso's outline, closed from its last point to its first (the even-odd rule)
  function enclose(d, g) {
    var p = d.path, e = g.extent, dx = (e[1] - e[0]) / g.ncols, dy = (e[3] - e[2]) / g.nrows, lo = [Infinity, Infinity], hi = [-Infinity, -Infinity], i, j;
    for (i = 0; i < p.length; i++) { lo[0] = Math.min(lo[0], p[i].lon); hi[0] = Math.max(hi[0], p[i].lon); lo[1] = Math.min(lo[1], p[i].lat); hi[1] = Math.max(hi[1], p[i].lat); }
    var c0 = Math.max(0, Math.floor((lo[0] - e[0]) / dx)), c1 = Math.min(g.ncols - 1, Math.floor((hi[0] - e[0]) / dx)), r0 = Math.max(0, Math.floor((lo[1] - e[2]) / dy)), r1 = Math.min(g.nrows - 1, Math.floor((hi[1] - e[2]) / dy));
    for (var row = r0; row <= r1; row++) for (var col = c0; col <= c1; col++) {
      var x = e[0] + (col + 0.5) * dx, y = e[2] + (row + 0.5) * dy, inside = false;
      for (i = 0, j = p.length - 1; i < p.length; j = i++)
        if ((p[i].lat > y) !== (p[j].lat > y) && x < (p[j].lon - p[i].lon) * (y - p[i].lat) / (p[j].lat - p[i].lat) + p[i].lon) inside = !inside;
      if (inside) { d.touched[(g.nrows - 1 - row) * g.ncols + col] = 1; d.count++; }
    }
    if (!d.count) for (i = 0; i < p.length; i++) { var c = cellAt(g, p[i]); if (!d.touched[c.i]) { d.touched[c.i] = 1; d.count++; } }   // an outline around no center: the cells it runs through
  }
  // the stroke's cells join the region, or leave it: the field is written once, when a cell changes
  function writeStroke(d, g) {
    var out = maskOf(d.wrap, g).split(""), v = d.erase ? "0" : "1", changed = 0;
    for (var i = 0; i < out.length; i++) if (d.touched[i] && out[i] !== v) { out[i] = v; changed++; }
    d.wrap.dataset.stroke = d.kind + (d.erase ? " erase" : " add") + ": " + d.count + " cells, " + changed + " changed";   // the last stroke (a browser check reads it)
    return changed > 0 && setMask(field(d.wrap, "cells"), out.join(""));
  }

  function end() {
    var d = drag; drag = null;
    if (d) { try { d.wrap.releasePointerCapture(d.id); } catch (err) {} d.wrap.classList.remove("region-drawing"); }
    if (d && d.tip && window.PortalTip) window.PortalTip.hide();   // the tip that said the box under the drag
    return d;
  }
  document.addEventListener("pointerdown", function (e) {
    var wrap = wrapOf(e.target);
    if (drag && e.pointerId === drag.id) drop(end());            // the same pointer pressed again: its last stroke ended unseen
    if (!wrap || drag || (e.button !== undefined && e.button > 0) || !draws(wrap)) return;
    var G = geo(wrap);
    if (!G) return;
    var a = lonlat(G, e.clientX, e.clientY);
    if (!a.inside) return;                                       // the title and the color scale are not the map
    if (isChoice(document.activeElement)) document.activeElement.blur();   // the arrow keys go back to the months
    var kind = choice(wrap, "region") === "box" ? "box" : choice(wrap, "tool") === "brush" ? "brush" : "lasso";
    drag = { wrap: wrap, id: e.pointerId, kind: kind, x0: e.clientX, y0: e.clientY, a: a, last: a, G: G, rect: null, box: null, moved: false };
    if (kind !== "box") {
      drag.erase = choice(wrap, "stroke") === "erase"; drag.width = Number(choice(wrap, "brush")) || 3; drag.f = frac(G.g);
      drag.touched = new Uint8Array(G.g.ncols * G.g.nrows); drag.count = 0; drag.d = ""; drag.path = [a];
      if (kind === "brush") paint(drag, G, a, a);                // the brush marks its first cells at once
    }
    try { wrap.setPointerCapture(e.pointerId); } catch (err) {}  // the stroke goes on when the pointer leaves the map
    wrap.classList.add("region-drawing");
    if (window.PortalTip) window.PortalTip.hide();               // the hover tip would cover the place under the pointer
    e.preventDefault();
  });
  window.addEventListener("pointermove", function (e) {
    var d = drag;
    if (!d || e.pointerId !== d.id) return;
    var far = Math.abs(e.clientX - d.x0) >= MIN || Math.abs(e.clientY - d.y0) >= MIN;
    if (!d.moved && !far && d.kind !== "brush") return;
    var G = geo(d.wrap) || d.G, p = lonlat(G, e.clientX, e.clientY);   // measured again: the page may have scrolled
    d.moved = d.moved || far;
    d.px = e.clientX; d.py = e.clientY;
    if (d.kind === "box") { d.box = snap(G.g, d.a, p); showBox(d, G, d.box); }
    else if (d.kind === "brush") { paint(d, G, d.last, p); d.last = p; }
    else { d.path.push(p); trace(d, G); }
    e.preventDefault();
  });
  window.addEventListener("pointerup", function (e) {
    if (!drag || e.pointerId !== drag.id) return;
    var d = end(), G = geo(d.wrap) || d.G, wrote;
    if (d.kind === "box") {
      if (!d.moved || !d.box) { drop(d); return; }               // a click: nothing changes
      wrote = writeBox(d.wrap, d.box);
    } else {
      if (d.kind === "lasso") { if (d.moved && d.path.length > 2) enclose(d, G.g); else { d.touched[cellAt(G.g, d.a).i] = 1; d.count = 1; } }   // a click of the lasso: the cell under the pointer
      wrote = writeStroke(d, G.g);
    }
    if (wrote) sent(d); else drop(d);                            // nothing changed: nothing to send
  });
  window.addEventListener("pointercancel", function (e) { if (drag && e.pointerId === drag.id) drop(end()); });
  window.addEventListener("blur", function () { if (drag) drop(end()); });   // the window left in the middle of a stroke
  document.addEventListener("keydown", function (e) { if (drag && e.key === "Escape") drop(end()); });
  // while a stroke is under way the browser does not start its own: no drag of the image, no selection of text
  document.addEventListener("dragstart", function (e) { if (wrapOf(e.target)) e.preventDefault(); });
  document.addEventListener("selectstart", function (e) { if (drag) e.preventDefault(); });
  // the hover tip stays away during a stroke (www/hover.js listens on the document, after this listener of the capture phase)
  document.addEventListener("mousemove", function (e) { if (drag) e.stopPropagation(); }, true);
  // Undo and Clear of the drawn region: the buttons name the region's inputs by the prefix the maps name them by
  document.addEventListener("click", function (e) {
    var b = e.target && e.target.closest ? e.target.closest(".region-undo, .region-clear") : null;
    if (!b) return;
    var el = document.getElementById(b.dataset.prefix + "cells");
    if (!el) return;
    if (b.classList.contains("region-undo")) { if (el._undo && el._undo.length) setMask(el, el._undo.pop(), false); }
    else if (el.value.indexOf("1") > -1) setMask(el, el.value.replace(/1/g, "0"));
  });
  // a choice of the region's block made with a mouse or a finger gives the focus back (see the head)
  var pressed = 0;   // when a pointer last went down or came up in the region's block: the click of a pointer follows its release at once, however long it was held
  function isChoice(t) { return !!(t && t.matches && t.matches(".region-block input[type=radio]")); }
  ["pointerdown", "pointerup"].forEach(function (k) {
    document.addEventListener(k, function (e) { if (e.target && e.target.closest && e.target.closest(".region-block")) pressed = Date.now(); }, true);
  });
  document.addEventListener("click", function (e) {
    var t = e.target;
    if (isChoice(t) && Date.now() - pressed < 700) setTimeout(function () { if (document.activeElement === t) t.blur(); }, 0);
  });
  document.addEventListener("change", function (e) { if (e.target && e.target.name && /region$/.test(e.target.name)) sync(); });
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", sync); else sync();
  window.PortalDraw = { snap: snap, numbers: numbers, sync: sync };   // for a browser check
})();
