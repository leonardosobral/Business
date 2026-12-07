(() => {
    const section = document.querySelector('[data-zone-purchase]');
    if (!section) return;

    const preview = section.querySelector('[data-zone-preview]');
    const brand = section.querySelector('[name="zone_brand"]');
    const name = section.querySelector('[name="zone_name"]');
    const color = section.querySelector('[name="zone_color"]');
    const logo = section.querySelector('[name="zone_logo"]');
    const brandText = preview.querySelector('[data-zone-preview-brand]');
    const nameText = preview.querySelector('[data-zone-preview-name]');
    const colorCode = section.querySelector('[data-zone-color-code]');
    const image = preview.querySelector('[data-zone-preview-logo]');
    const imageError = preview.querySelector('[data-zone-preview-error]');
    const reservedColors = ['#FAB120', '#222222'];

    function updateNames() {
        brandText.textContent = brand.value.trim();
        nameText.textContent = name.value.trim();
        nameText.hidden = !nameText.textContent || nameText.textContent === brandText.textContent;
    }

    function updateColor() {
        const value = color.value.toUpperCase();
        color.setCustomValidity(reservedColors.includes(value) ? 'Escolha outra cor. Esta cor é reservada ao GoRunners.' : '');
        colorCode.value = value;
        preview.style.setProperty('--zone-preview-color', value);
    }

    function updateLogo() {
        const value = logo.value.trim();
        imageError.hidden = true;
        if (!value || !/^https:\/\/[^\s]+$/i.test(value) || !logo.validity.valid) {
            image.hidden = true;
            image.removeAttribute('src');
            return;
        }
        if (image.getAttribute('src') !== value) {
            image.hidden = true;
            image.setAttribute('src', value);
        } else if (image.complete) {
            image.hidden = !image.naturalWidth;
            imageError.hidden = Boolean(image.naturalWidth);
        }
    }

    image.addEventListener('load', () => { image.hidden = false; });
    image.addEventListener('error', () => {
        image.hidden = true;
        imageError.hidden = !image.hasAttribute('src');
    });
    brand.addEventListener('input', updateNames);
    name.addEventListener('input', updateNames);
    color.addEventListener('input', updateColor);
    logo.addEventListener('change', updateLogo);
    updateNames();
    updateColor();
    updateLogo();
})();
