// Dialogs and mobile menu
document.addEventListener('click', event => {
    const opener = event.target.closest('[data-dialog]');
    if (opener) { const dialog = document.getElementById(opener.dataset.dialog); if (dialog) { dialog.opener = opener; dialog.showModal(); } }
    const closer = event.target.closest('[data-close-dialog]');
    if (closer) closer.closest('dialog').close();
    const toggle = event.target.closest('.navigation-toggle');
    const menu = document.getElementById('app-navigation');
    if (toggle) { const open = menu.classList.toggle('is-open'); toggle.setAttribute('aria-expanded', String(open)); }
    else if (menu?.classList.contains('is-open') && event.target.closest('#app-navigation a')) {
        menu.classList.remove('is-open');
        document.querySelector('.navigation-toggle').setAttribute('aria-expanded', 'false');
    }
});
document.querySelectorAll('dialog').forEach(dialog => {
    dialog.addEventListener('close', () => dialog.opener?.focus());
    if (dialog.dataset.reopen === 'true') {
        // A failed save reopens its dialog, so show the page's error message inside it
        const error = document.querySelector('.app-main > .error-notice');
        if (error) dialog.querySelector('h2').after(error);
        dialog.showModal();
    }
});

// Buyer or supplier fields
const roleOptions = document.querySelectorAll('input[name="Role"]');
const wantedRole = new URLSearchParams(location.search).get('role');
roleOptions.forEach(option => { if (option.value === wantedRole) option.checked = true; });
function showProfileFields() {
    document.querySelectorAll('.profile-fields').forEach(container => {
        const role = document.querySelector('input[name="Role"]:checked')?.value || container.dataset.currentRole;
        container.querySelectorAll('[data-profile-role]').forEach(section => { section.hidden = section.dataset.profileRole !== role; });
    });
}
roleOptions.forEach(option => option.addEventListener('change', showProfileFields));
showProfileFields();

// Proportional box drawing from length, width and height
function drawBox(target, length, width, height) {
    if (!(length > 0 && width > 0 && height > 0)) { length = width = height = 1; target.style.opacity = '.3'; }
    else target.style.opacity = '';
    const cos = Math.cos(Math.PI / 6), sin = 0.5;
    const point = (x, y, z) => [(x - y) * cos, (x + y) * sin - z];
    const faces = [
        [[0, width, 0], [length, width, 0], [length, width, height], [0, width, height], 'rgba(25,224,111,.30)'],
        [[length, 0, 0], [length, width, 0], [length, width, height], [length, 0, height], 'rgba(25,224,111,.14)'],
        [[0, 0, height], [length, 0, height], [length, width, height], [0, width, height], 'rgba(125,240,174,.50)']
    ];
    const xs = [-width * cos, length * cos], ys = [-height, (length + width) * sin];
    const pad = Math.max(xs[1] - xs[0], ys[1] - ys[0]) * 0.03;
    const polygons = faces.map(face => `<polygon points="${face.slice(0, 4).map(p => point(...p).join(',')).join(' ')}" fill="${face[4]}"/>`).join('');
    target.innerHTML = `<svg viewBox="${xs[0] - pad} ${ys[0] - pad} ${xs[1] - xs[0] + pad * 2} ${ys[1] - ys[0] + pad * 2}" aria-hidden="true">${polygons}</svg>`;
}
document.querySelectorAll('.box-drawing[data-length]').forEach(box => drawBox(box, +box.dataset.length, +box.dataset.width, +box.dataset.height));

// Landing page walkthrough
const tabs = Array.from(document.querySelectorAll('.walkthrough [role="tab"]'));
function selectTab(index, focus) {
    tabs.forEach((tab, i) => {
        tab.setAttribute('aria-selected', String(i === index));
        tab.tabIndex = i === index ? 0 : -1;
        tab.classList.toggle('is-reached', i <= index);
        document.getElementById(tab.getAttribute('aria-controls')).hidden = i !== index;
    });
    if (focus) tabs[index].focus();
}
tabs.forEach((tab, index) => {
    tab.addEventListener('click', () => selectTab(index));
    tab.addEventListener('keydown', event => {
        const move = { ArrowRight: index + 1, ArrowLeft: index - 1, Home: 0, End: tabs.length - 1 }[event.key];
        if (move === undefined) return;
        event.preventDefault();
        selectTab((move + tabs.length) % tabs.length, true);
    });
});
