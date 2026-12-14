'use strict';
const copyButton = document.getElementById('ts-copy');
const webhookField = document.getElementById('ts-url');
copyButton.addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText(webhookField.value);
    copyButton.textContent = 'URL copiada';
  } catch {
    webhookField.select();
    copyButton.textContent = 'Copie o texto selecionado';
  }
});
