// The region over the map of the Data Export page (issue #3, step 4). The overlay is an <svg> that
// covers the map's image, in fractions of the image (viewBox 0 0 1 1). A "portal-region" message
// (R/mod_data.R, region_message()) carries the grid, the plot region of the image, and for a box
// its edges as typed, whether it can be used, and the cells it holds as a string of 0 and 1 in cell
// order. Drawn here: a veil over every cell the region does not hold, and the box as typed, dashed
// (red when the box cannot be used). The server decides which cells a region holds; this script
// only draws what it is told.
Shiny.addCustomMessageHandler("portal-region", function (msg) {
  var svg = document.getElementById(msg.id);
  if (!svg) return;
  while (svg.firstChild) svg.removeChild(svg.firstChild);
  svg.dataset.type = msg.type;
  svg.dataset.cells = "";
  svg.dataset.box = "";
  if (msg.type !== "box") return;
  var NS = "http://www.w3.org/2000/svg", plt = msg.plt, usr = msg.usr, ext = msg.extent;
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
