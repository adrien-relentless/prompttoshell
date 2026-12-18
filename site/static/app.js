document.addEventListener("click", async (e) => {
  const b = e.target.closest("button.copy");
  if (!b) return;
  try {
    await navigator.clipboard.writeText(b.dataset.copy);
    b.textContent = "Copié";
  } catch {
    b.textContent = "Échec";
  }
  setTimeout(() => (b.textContent = "Copier"), 1500);
});
