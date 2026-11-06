// The keyboard: left and right arrows step a month, Home and End jump to the ends, Space presses the
// slider's own play button. Ignored while a text or select input has the focus. The key goes to the
// server as input$keys (an event, so repeated presses all count); the month control acts on it.
document.addEventListener("keydown", function (e) {
  var t = document.activeElement, tag = t && t.tagName;
  if (tag === "INPUT" || tag === "SELECT" || tag === "TEXTAREA" || (t && t.isContentEditable)) return;
  if (e.key === " ") {
    var b = document.querySelector(".slider-animate-button");
    if (b) { e.preventDefault(); b.click(); }
    return;
  }
  if (e.key === "ArrowLeft" || e.key === "ArrowRight" || e.key === "Home" || e.key === "End") {
    e.preventDefault();
    Shiny.setInputValue("keys", { key: e.key, t: Date.now() }, { priority: "event" });
  }
});
