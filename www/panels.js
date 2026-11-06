// The panels' images are built once; the server swaps their sources with messages, so the picture
// shown stays until the next one has loaded and nothing flashes when the months change quickly.
// "portal-img": one image (the map, a histogram, the samples, a thumbnail): src, alt, title, the
// month for a thumbnail's click and whether its slot is empty. "portal-series": the series image, the
// geometry the series slider needs and the month line's position (hidden when absent).
Shiny.addCustomMessageHandler("portal-img", function (msg) {
  var el = document.getElementById(msg.id);
  if (!el) return;
  if (msg.src !== undefined && el.getAttribute("src") !== msg.src) el.src = msg.src;
  if (msg.alt !== undefined) el.alt = msg.alt;
  if (msg.title !== undefined) el.title = msg.title;
  if (msg.yrmo !== undefined) el.dataset.yrmo = msg.yrmo || "";
  if (msg.none !== undefined) { var slot = el.closest(".thumb"); if (slot) slot.classList.toggle("thumb-none", !!msg.none); }
});
Shiny.addCustomMessageHandler("portal-series", function (msg) {
  var wrap = document.getElementById(msg.id);
  if (!wrap) return;
  var img = wrap.querySelector(".series-img"), line = wrap.querySelector(".month-line");
  if (img) {
    if (msg.src !== undefined && img.getAttribute("src") !== msg.src) img.src = msg.src;
    if (msg.alt !== undefined) img.alt = msg.alt;
    if (msg.title !== undefined) img.title = msg.title;
  }
  ["x0", "x1", "n"].forEach(function (k) { if (msg[k] !== undefined) wrap.dataset[k] = msg[k]; });
  if (line) {
    if (msg.left === undefined || msg.left === null) line.style.display = "none";
    else { line.style.display = ""; line.style.left = msg.left + "%"; line.style.top = msg.top + "%"; line.style.height = msg.height + "%"; }
  }
});
