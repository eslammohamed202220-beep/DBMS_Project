const lines = document.getElementById('request-lines');
const template = lines.firstElementChild.cloneNode(true);
function renumber() {
    Array.from(lines.children).forEach((line, index) => {
        line.querySelector('legend').textContent = `Item ${index + 1}`;
        line.querySelector('[data-remove-line]').hidden = lines.children.length === 1;
        line.querySelectorAll('[name],[id],[for],[data-valmsg-for]').forEach(element => {
            ['name','id','for','data-valmsg-for'].forEach(attribute => {
                const value = element.getAttribute(attribute);
                if (value) element.setAttribute(attribute, value.replace(/Lines\[\d+\]/g, `Lines[${index}]`).replace(/Lines_\d+__/g, `Lines_${index}__`));
            });
        });
    });
}

// Live size preview, so a wrong unit is easy to spot
function previewSize(line) {
    const read = field => parseFloat(line.querySelector(`[name$=".${field}"]`).value);
    const [length, width, height] = [read('Length'), read('Width'), read('Height')];
    drawBox(line.querySelector('.box-drawing'), length, width, height);
    const metres = value => `${+(value / 1000).toFixed(3)} m`;
    line.querySelector('[data-size-text]').textContent = length > 0 && width > 0 && height > 0
        ? `${metres(length)} long, ${metres(width)} wide, ${metres(height)} high`
        : 'Enter the length, width and height to see the size.';
}
document.getElementById('add-request-line').addEventListener('click', () => {
    if (lines.children.length >= 100) return;
    const line = template.cloneNode(true);
    line.querySelectorAll('input').forEach(input => { input.value = input.name.endsWith('.Quantity') ? '1' : ''; input.classList.remove('input-validation-error'); });
    line.querySelectorAll('[data-valmsg-for]').forEach(span => { span.textContent = ''; span.classList.remove('field-validation-error'); });
    lines.appendChild(line); renumber(); previewSize(line); line.querySelector('input').focus();
});
lines.addEventListener('click', event => {
    if (event.target.closest('[data-remove-line]') && lines.children.length > 1) { event.target.closest('fieldset').remove(); renumber(); }
});
lines.addEventListener('input', event => previewSize(event.target.closest('fieldset')));
renumber();
Array.from(lines.children).forEach(previewSize);
