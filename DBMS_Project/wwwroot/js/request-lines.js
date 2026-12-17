const lines = document.getElementById('request-lines');
const template = lines.firstElementChild.cloneNode(true);
function renumber() {
    Array.from(lines.children).forEach((line, index) => {
        line.querySelector('legend').textContent = `Item ${index + 1}`;
        line.querySelectorAll('[name],[id],[for],[data-valmsg-for]').forEach(element => {
            ['name','id','for','data-valmsg-for'].forEach(attribute => {
                const value = element.getAttribute(attribute);
                if (value) element.setAttribute(attribute, value.replace(/Lines\[\d+\]/g, `Lines[${index}]`).replace(/Lines_\d+__/g, `Lines_${index}__`));
            });
        });
    });
}
document.getElementById('add-request-line').addEventListener('click', () => {
    if (lines.children.length >= 100) return;
    const line = template.cloneNode(true);
    line.querySelectorAll('input').forEach(input => { input.value = input.name.endsWith('.Quantity') ? '1' : ''; input.classList.remove('input-validation-error'); });
    line.querySelectorAll('[data-valmsg-for]').forEach(span => { span.textContent = ''; span.classList.remove('field-validation-error'); });
    lines.appendChild(line); renumber(); line.querySelector('input').focus();
});
lines.addEventListener('click', event => {
    if (event.target.closest('[data-remove-line]') && lines.children.length > 1) { event.target.closest('fieldset').remove(); renumber(); }
});
