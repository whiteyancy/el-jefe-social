// Compatibility bridge for older cached EL JEFE pages.
// Authentication is owned by index.html; never create a second Supabase login flow.
(() => {
  function wireLegacyLoginButton() {
    const button = document.getElementById("loginBtn");
    if (!button || button.dataset.jefeLoginBridge === "true") return;
    button.dataset.jefeLoginBridge = "true";
    button.addEventListener("click", () => {
      if (typeof window.login === "function") {
        window.login();
        return;
      }
      const message = document.getElementById("message");
      if (message) message.textContent = "EL JEFE is still loading. Please wait a moment and try again.";
    });
  }
  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", wireLegacyLoginButton, { once: true });
  } else {
    wireLegacyLoginButton();
  }
})();