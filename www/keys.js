// The keyboard and the play button. Left and right arrows step a month, down and up arrows a year,
// Home and End jump to the ends; the key goes to the server as input$keys (an event, so repeated
// presses all count) and the month control acts on it. Space and the sidebar's play button press the
// slider's own animate button (kept off screen by portal.css) and mirror its playing state on the
// play button. Keys are ignored while a text or select input has the focus, and while a dialog is
// open (the Export dialog): a dialog stops only Escape, and its own controls use the arrows and
// Space. Opening a dialog pauses the play, so the months do not run on behind it.
(function () {
  function animButton() { return document.querySelector(".slider-animate-button"); }
  function playButton() { return document.querySelector(".month-play"); }
  function dialogOpen() { return !!document.querySelector(".modal.show, .modal-backdrop"); }
  function isPlaying() { var a = animButton(); return !!(a && a.classList.contains("playing")); }
  var told = false;   // the playing state the server holds (input$playing): the panels of a region are not drawn while the months play (issue #19, step 5)
  function syncPlay() {
    var a = animButton(), p = playButton();
    if (!p) return;
    var playing = !!(a && a.classList.contains("playing"));
    if (playing !== told && window.Shiny && Shiny.setInputValue) { told = playing; Shiny.setInputValue("playing", playing); }
    var i = p.querySelector("i"), c = p.querySelector(".btn-caption");
    if (i) i.className = playing ? "fa fa-pause" : "fa fa-play";
    if (c) c.textContent = playing ? "pause" : "play";
  }
  function togglePlay() {
    var a = animButton();
    if (a) { a.click(); setTimeout(syncPlay, 50); }
  }
  document.addEventListener("click", function (e) {
    if (!e.target.closest) return;
    if (e.target.closest(".month-play")) togglePlay();
    else if (e.target.closest(".export-open") && isPlaying()) togglePlay();
  });
  // any dialog, however it was opened
  $(document).on("show.bs.modal", function () { if (isPlaying()) togglePlay(); });
  var lastKey = 0;
  document.addEventListener("keydown", function (e) {
    if (dialogOpen()) return;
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
