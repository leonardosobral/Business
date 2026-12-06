(() => {
  const button = document.querySelector('[data-conversion-copy]');
  if (!button) return;

  const address = document.getElementById('conversion-pixel-url');
  const status = document.querySelector('[data-conversion-copy-status]');
  button.hidden = false;
  button.addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(address.value);
      status.textContent = 'URL copiada.';
    } catch {
      address.focus();
      address.select();
      status.textContent = 'URL selecionada. Use o comando Copiar do seu dispositivo.';
    }
  });
})();
