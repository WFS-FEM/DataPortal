// "All months available" (the Data page, issue #3). A button of class range-all sets the four
// selects of a month range (R/month_range.R) to the first and the last month it names: data-prefix
// is the prefix of the selects' ids (the module's namespace), data-from and data-to the two months
// as yrmo. The selects are set here, in the browser, and report their new values as any pick does,
// so the server never sets an input and no echo can replay.
document.addEventListener("click", function (e) {
  var b = e.target && e.target.closest ? e.target.closest(".range-all") : null;
  if (!b) return;
  var set = function (id, v) {
    var s = document.getElementById(b.dataset.prefix + id);
    if (!s || s.value === v) return;
    s.value = v;
    s.dispatchEvent(new Event("change", { bubbles: true }));
  };
  var from = b.dataset.from, to = b.dataset.to;
  set("from_year", from.slice(0, 4)); set("from_month", from.slice(4, 6));
  set("to_year", to.slice(0, 4)); set("to_month", to.slice(4, 6));
});
