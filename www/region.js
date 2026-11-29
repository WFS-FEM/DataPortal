// The region over a map: the map of the Data Export page (issue #3, step 4) and the Dashboard's
// (issue #19, step 2). The overlay is an <svg> that covers the map's picture, in fractions of the
// picture (viewBox 0 0 1 1): on the Data Export page it fills the map's wrapper, which has the
// picture's shape; on the Dashboard it fills a box that www/regionview.js keeps on the picture.
// A "portal-region" message (R/mod_region.R, region_overlay_message()) carries the grid, the plot
// region of the image, and for a box its edges as typed, whether it can be used, and the cells it
// holds as a string of 0 and 1 in cell order. Drawn here: a veil over every cell the region does not hold, and the box as typed, dashed
// (red when the box cannot be used). For a drawn region (step 6) the message carries the cells as
// given, land cells among them, and the outline of that set is drawn, dashed, with the veil over
// every cell without data. The server decides which cells a region holds; this script only draws
// what it is told.
// With a box or a drawn region come the lines of longitude and latitude at whole degrees, each with
// its number (the graticule), so that the numbers of the four fields can be found on the map. The
// place under the pointer is read in the map's hover tip, with the cell's value (www/hover.js); the
// line under the map that read it until then is gone from both maps (Holden, 29 Nov 2026).
(function () {
  var NS = "http://www.w3.org/2000/svg";
  // the layer of the graticule's numbers over the picture, beside the overlay, made once
  function labelsOf(svg) {
    var box = svg.parentNode, labels = box.querySelector(".region-labels");
    if (!labels) { labels = document.createElement("div"); labels.className = "region-labels"; labels.setAttribute("aria-hidden", "true"); box.appendChild(labels); }
    return labels;
  }
  Shiny.addCustomMessageHandler("portal-region", function (msg) {
    var svg = document.getElementById(msg.id);
    if (!svg) return;
    var p = { labels: labelsOf(svg) };
    while (svg.firstChild) svg.removeChild(svg.firstChild);
    while (p.labels.firstChild) p.labels.removeChild(p.labels.firstChild);
    svg.dataset.type = msg.type;
    svg.dataset.cells = "";
    svg.dataset.box = "";
    svg.dataset.lines = "";
    svg.dataset.listed = "";
    if (msg.type !== "box" && msg.type !== "cells") return;
    var plt = msg.plt, usr = msg.usr, ext = msg.extent;
    // longitude and latitude to fractions of the image: through the plot region, the y axis downward
    function fx(lon) { return plt[0] + (lon - usr[0]) / (usr[1] - usr[0]) * (plt[1] - plt[0]); }
    function fy(lat) { return 1 - (plt[2] + (lat - usr[2]) / (usr[3] - usr[2]) * (plt[3] - plt[2])); }
    function n(v) { return v.toFixed(5); }
    if (msg.mask) {
      var dx = (ext[1] - ext[0]) / msg.ncols, dy = (ext[3] - ext[2]) / msg.nrows, d = "", held = 0;
      for (var r = 0; r < msg.nrows; r++) {
        var y0 = fy(ext[3] - r * dy), y1 = fy(ext[3] - (r + 1) * dy), c = 0;
        while (c < msg.ncols) {                       // one rectangle per run of cells outside the region
          if (msg.mask.charAt(r * msg.ncols + c) === "1") { held++; c++; continue; }
          var c0 = c;
          while (c < msg.ncols && msg.mask.charAt(r * msg.ncols + c) !== "1") c++;
          d += "M" + n(fx(ext[0] + c0 * dx)) + " " + n(y0) + "H" + n(fx(ext[0] + c * dx)) + "V" + n(y1) + "H" + n(fx(ext[0] + c0 * dx)) + "Z";
        }
      }
      var veil = document.createElementNS(NS, "path");
      veil.setAttribute("d", d); veil.setAttribute("class", "region-veil");
      svg.appendChild(veil);
      svg.dataset.cells = String(held);
    }
    // the graticule: a line at every whole degree inside the map, its number at the map's lower edge
    // (longitudes) or right edge (latitudes); a line that would fall on the map's frame is left out
    var g = "", lines = [], ex = (usr[1] - usr[0]) * 0.02, ey = (usr[3] - usr[2]) * 0.02;
    function label(text, x, y, cls) {
      var s = document.createElement("span");
      s.className = cls; s.textContent = text; s.style.left = (x * 100).toFixed(3) + "%"; s.style.top = (y * 100).toFixed(3) + "%";
      p.labels.appendChild(s);
    }
    for (var lon = Math.ceil(usr[0] + ex); lon <= Math.floor(usr[1] - ex); lon++) {
      g += "M" + n(fx(lon)) + " " + n(fy(usr[3])) + "V" + n(fy(usr[2]));
      label(lon + "°", fx(lon), fy(usr[2]), "lon"); lines.push(lon);
    }
    for (var lat = Math.ceil(usr[2] + ey); lat <= Math.floor(usr[3] - ey); lat++) {
      g += "M" + n(fx(usr[0])) + " " + n(fy(lat)) + "H" + n(fx(usr[1]));
      label(lat + "°", fx(usr[1]), fy(lat), "lat"); lines.push(lat);
    }
    if (g) {
      var grat = document.createElementNS(NS, "path");
      grat.setAttribute("d", g); grat.setAttribute("class", "region-graticule");
      svg.appendChild(grat);
      svg.dataset.lines = lines.join(",");
    }
    // a drawn region: the outline of the cells as given, the edges between a cell of the set and a cell outside it,
    // each run of edges on one line as one stroke, so the dashes run on along it
    if (msg.listed) {
      var L = msg.listed, nc = msg.ncols, nw = msg.nrows, cw = (ext[1] - ext[0]) / nc, ch = (ext[3] - ext[2]) / nw, o = "", count = 0, k, i, start;
      var has = function (row, col) { return row >= 0 && row < nw && col >= 0 && col < nc && L.charAt(row * nc + col) === "1"; };
      for (i = 0; i < L.length; i++) if (L.charAt(i) === "1") count++;
      for (k = 0; k <= nw; k++) {                       // the lines between two rows, and the grid's north and south edges
        for (i = 0, start = -1; i <= nc; i++) {
          var edge = i < nc && has(k - 1, i) !== has(k, i);
          if (edge && start < 0) start = i;
          if (!edge && start >= 0) { o += "M" + n(fx(ext[0] + start * cw)) + " " + n(fy(ext[3] - k * ch)) + "H" + n(fx(ext[0] + i * cw)); start = -1; }
        }
      }
      for (k = 0; k <= nc; k++) {                       // the lines between two columns, and the grid's west and east edges
        for (i = 0, start = -1; i <= nw; i++) {
          var side = i < nw && has(i, k - 1) !== has(i, k);
          if (side && start < 0) start = i;
          if (!side && start >= 0) { o += "M" + n(fx(ext[0] + k * cw)) + " " + n(fy(ext[3] - start * ch)) + "V" + n(fy(ext[3] - i * ch)); start = -1; }
        }
      }
      var outline = document.createElementNS(NS, "path");
      outline.setAttribute("d", o); outline.setAttribute("class", "region-outline" + (msg.ok ? "" : " region-refused"));
      svg.appendChild(outline);
      svg.dataset.listed = String(count);
    }
    if (msg.box) {
      var b = [].concat(msg.box), x0 = fx(b[0]), x1 = fx(b[1]), ya = fy(b[3]), yb = fy(b[2]);
      var rect = document.createElementNS(NS, "rect");
      rect.setAttribute("x", n(Math.min(x0, x1))); rect.setAttribute("y", n(Math.min(ya, yb)));
      rect.setAttribute("width", n(Math.abs(x1 - x0))); rect.setAttribute("height", n(Math.abs(yb - ya)));
      rect.setAttribute("class", "region-box" + (msg.ok ? "" : " region-refused"));
      svg.appendChild(rect);
      svg.dataset.box = b.join(",");
    }
  });
})();
