// Select the checkout before OAuth credentials are removed from the URL.
// The Dart client validates the provider, state, nonce and tab-bound choice.
(() => {
  const source = document.currentScript;
  const query = new URLSearchParams(location.search);
  let checkout = query.get('checkout') === 'sbp';
  if (!checkout && location.hash.startsWith('#pdd-oauth=')) {
    try {
      const pending = JSON.parse(sessionStorage.getItem('pdd_web_oauth_pending'));
      checkout = ['weekly', 'monthly', 'threeMonths', 'sixMonths'].includes(pending?.checkoutTier);
    } catch { /* The ordinary app handles missing state. */ }
  }
  const script = document.createElement('script');
  script.async = true;
  script.src = checkout ? source.dataset.checkout : source.dataset.previous;
  if (!checkout) {
    if (source.dataset.app) script.dataset.app = source.dataset.app;
    if (source.dataset.school) script.dataset.school = source.dataset.school;
  }
  document.head.appendChild(script);
})();
