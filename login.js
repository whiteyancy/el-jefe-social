(() => {
  const SUPABASE_URL = "https://chthnznwtytqjfsvukcx.supabase.co";
  const SUPABASE_KEY = "sb_publishable_srtUkuBsM4Hi3DU-00v32A_MSlqfc4X";
  function initLogin() {
    const button = document.getElementById("loginBtn");
    if (!button || button.dataset.loginReady === "true") return;
    button.dataset.loginReady = "true";
    button.addEventListener("click", async () => {
      const message = document.getElementById("message");
      const email = document.getElementById("email")?.value.trim();
      const password = document.getElementById("password")?.value;
      const say = (value) => { if (message) message.textContent = value; };
      if (!email || !password) { say("Enter your email and password."); return; }
      button.disabled = true;
      say("Logging in...");
      try {
        const client = window.jefeDb;
        if (!client) throw new Error("EL JEFE authentication is still starting. Refresh the page and try again.");
        const { data, error } = await client.auth.signInWithPassword({ email, password });
        if (error) throw error;
        if (!data?.user) throw new Error("Login did not return a user. Please try again.");
        if (typeof window.jefeShowApp !== "function") throw new Error("Your account was accepted, but EL JEFE did not finish loading. Please refresh and try again.");
        window.jefeShowApp(data.user);
        say("Logged in successfully.");
      } catch (error) {
        say("Login error: " + (error?.message || String(error)));
      } finally { button.disabled = false; }
    });
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", initLogin, { once: true });
  else initLogin();
})();