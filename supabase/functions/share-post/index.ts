import { serve } from "https://deno.land/std@0.224.0/http/server.ts";

const APP_URL = "https://whiteyancy.github.io/el-jefe-social/";

function esc(value: unknown) {
  return String(value ?? "").replace(/[&<>"']/g, (ch) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  }[ch]!));
}

function plain(value: unknown, max = 220) {
  return String(value ?? "").replace(/\s+/g, " ").trim().slice(0, max);
}

serve(async (req) => {
  const requestUrl = new URL(req.url);
  const id = requestUrl.searchParams.get("id");
  if (!id || !/^[0-9a-f-]{36}$/i.test(id)) {
    return Response.redirect(APP_URL, 302);
  }

  const base = Deno.env.get("SUPABASE_URL")!;
  const key = Deno.env.get("SUPABASE_ANON_KEY")!;
  const headers = { apikey: key, Authorization: `Bearer ${key}` };
  const api = (table: string, query: string) =>
    fetch(`${base}/rest/v1/${table}?${query}`, { headers });

  try {
    const postResponse = await api("posts",
      `id=eq.${encodeURIComponent(id)}&select=id,user_id,content,image_url,media_type,shared_post_id&limit=1`);
    if (!postResponse.ok) throw new Error("Post lookup failed");
    const posts = await postResponse.json();
    let post = posts?.[0];
    if (!post) return Response.redirect(APP_URL, 302);

    if (post.shared_post_id) {
      const originalResponse = await api("posts",
        `id=eq.${encodeURIComponent(post.shared_post_id)}&select=id,user_id,content,image_url,media_type&limit=1`);
      const originals = originalResponse.ok ? await originalResponse.json() : [];
      if (originals?.[0]) post = originals[0];
    }

    const profileResponse = await api("profiles",
      `id=eq.${encodeURIComponent(post.user_id)}&select=display_name,username&limit=1`);
    const profiles = profileResponse.ok ? await profileResponse.json() : [];
    const author = plain(profiles?.[0]?.display_name || profiles?.[0]?.username || "EL JEFE member", 80);
    const body = plain(post.content, 180);
    const description = body
      ? `${author} on EL JEFE: ${body}`
      : `Check out this post from ${author} on EL JEFE.`;
    const title = `${author} on EL JEFE`;
    const image = typeof post.image_url === "string" && /^https:\/\//i.test(post.image_url)
      ? post.image_url : "";
    const postUrl = new URL(APP_URL);
    postUrl.searchParams.set("post", post.id);

    const html = `<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(title)}</title>
<meta name="description" content="${esc(description)}">
<meta property="og:site_name" content="EL JEFE">
<meta property="og:type" content="article">
<meta property="og:title" content="${esc(title)}">
<meta property="og:description" content="${esc(description)}">
<meta property="og:url" content="${esc(requestUrl.toString())}">
${image ? `<meta property="og:image" content="${esc(image)}">
<meta property="og:image:secure_url" content="${esc(image)}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:image" content="${esc(image)}">` : `<meta name="twitter:card" content="summary">`}
<meta name="twitter:title" content="${esc(title)}">
<meta name="twitter:description" content="${esc(description)}">
<meta http-equiv="refresh" content="0;url=${esc(postUrl.toString())}">
</head><body><p>Opening this EL JEFE post… <a href="${esc(postUrl.toString())}">Tap here</a>.</p>
<script>location.replace(${JSON.stringify(postUrl.toString())});</script>
</body></html>`;

    return new Response(html, {
      headers: {
        "Content-Type": "text/html; charset=utf-8",
        "Cache-Control": "public, max-age=60, s-maxage=300",
        "X-Content-Type-Options": "nosniff",
      },
    });
  } catch {
    return Response.redirect(APP_URL, 302);
  }
});
