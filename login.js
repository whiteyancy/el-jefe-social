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
        if (!window.supabase?.createClient) throw new Error("Login service did not load. Refresh the page and try again.");
        const client = window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY);
        const { data, error } = await client.auth.signInWithPassword({ email, password });
        if (error) throw error;
        if (!data?.user) throw new Error("Login did not return a user. Please try again.");
        say("Login successful. Loading EL JEFE...");
        window.location.reload();
      } catch (error) {
        say("Login error: " + (error?.message || String(error)));
      } finally { button.disabled = false; }
    });
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", initLogin, { once: true });
  else initLogin();
})();