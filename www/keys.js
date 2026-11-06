// The keyboard and the play button. Left and right arrows step a month, down and up arrows a year,
// Home and End jump to the ends; the key goes to the server as input$keys (an event, so repeated
// presses all count) and the month control acts on it. Space and the sidebar's play button press the
// slider's own animate button (kept off screen by portal.css) and mirror its playing state on the
// play button. Keys are ignored while a text or select input has the focus.
(function () {
  function animButton() { return document.querySelector(".slider-animate-button"); }
  function playButton() { return document.querySelector(".month-play"); }
  function syncPlay() {
    var a = animButton(), p = playButton();
    if (!p) return;
    var playing = !!(a && a.classList.contains("playing"));
    var i = p.querySelector("i"), c = p.querySelector(".btn-caption");
    if (i) i.className = playing ? "fa fa-pause" : "fa fa-play";
    if (c) c.textContent = playing ? "pause" : "play";
  }
  function togglePlay() {
    var a = animButton();
    if (a) { a.click(); setTimeout(syncPlay, 50); }
  }
  document.addEventListener("click", function (e) {
    if (e.target.closest && e.target.closest(".month-play")) togglePlay();
  });
  var lastKey = 0;
  document.addEventListener("keydown", function (e) {
    var t = document.activeElement, tag = t && t.tagName;
    if (tag === "INPUT" || tag === "SELECT" || tag === "TEXTAREA" || (t && t.isContentEditable)) return;
    if (e.key === " ") { e.preventDefault(); if (!e.repeat) togglePlay(); return; }
    if (["ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown", "Home", "End"].indexOf(e.key) >= 0) {
      e.preventDefault();
      // a held key repeats about thirty times a second; ten steps a second is as fast as the panels follow
      if (e.repeat && Date.now() - lastKey < 100) return;
      lastKey = Date.now();
      Shiny.setInputValue("keys", { key: e.key, t: lastKey }, { priority: "event" });
    }
  });
  // the slider is rebuilt when the speed changes: the new animate button starts stopped
  $(document).on("shiny:value", function (e) { if (e.name === "month-slider") setTimeout(syncPlay, 100); });
})();
