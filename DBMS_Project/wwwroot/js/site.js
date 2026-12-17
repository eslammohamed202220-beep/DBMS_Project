// Native dialogs provide keyboard focus trapping; failed forms reopen on reload.
document.addEventListener('click', event => {
    const opener = event.target.closest('[data-dialog]');
    if (opener) { const dialog = document.getElementById(opener.dataset.dialog); if (dialog) { dialog.opener = opener; dialog.showModal(); } }
    const closer = event.target.closest('[data-close-dialog]');
    if (closer) closer.closest('dialog').close();
    const toggle = event.target.closest('.navigation-toggle');
    if (toggle) { const open = document.getElementById('app-navigation').classList.toggle('is-open'); toggle.setAttribute('aria-expanded', String(open)); }
});
document.querySelectorAll('dialog').forEach(dialog => {
    dialog.addEventListener('close', () => dialog.opener?.focus());
    if (dialog.dataset.reopen === 'true') dialog.showModal();
});

// Display only the profile fields relevant to the selected or existing subtype.
const roleSelect = document.getElementById('Input_Role');
function showProfileFields() {
    document.querySelectorAll('.profile-fields').forEach(container => {
        const role = roleSelect?.value || container.dataset.currentRole;
        container.querySelectorAll('[data-profile-role]').forEach(section => { section.hidden = section.dataset.profileRole !== role; });
    });
}
roleSelect?.addEventListener('change', showProfileFields);
showProfileFields();
