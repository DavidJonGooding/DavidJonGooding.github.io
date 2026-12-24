(function () {
  "use strict";
  const dialog = document.querySelector(".lightbox");
  if (!dialog || typeof dialog.showModal !== "function") return;
  const image = dialog.querySelector("img");
  const caption = dialog.querySelector("#lightbox-caption");
  const close = dialog.querySelector(".lightbox-close");
  let opener = null;

  document.querySelectorAll(".gallery .plate").forEach(function (link) {
    link.setAttribute("aria-haspopup", "dialog");
    link.addEventListener("click", function (event) {
      if (event.defaultPrevented || event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      const source = link.querySelector("img");
      const figureCaption = link.closest("figure").querySelector("figcaption");
      image.src = link.href;
      image.alt = source.alt;
      caption.textContent = figureCaption.textContent.replace(/\s+/g, " ").trim();
      opener = link;
      dialog.showModal();
      close.focus();
    });
  });

  close.addEventListener("click", function () { dialog.close(); });
  dialog.addEventListener("click", function (event) {
    if (event.target === dialog) dialog.close();
  });
  dialog.addEventListener("close", function () {
    if (opener) opener.focus();
    opener = null;
    image.removeAttribute("src");
  });
})();
