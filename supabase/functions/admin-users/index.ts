import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "https://hamd42.github.io",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (request.method !== "GET") return json({ error: "Method not allowed." }, 405);

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const authorization = request.headers.get("Authorization") || "";

    if (!supabaseUrl || !anonKey || !serviceRoleKey) {
      return json({ error: "Server configuration is incomplete." }, 500);
    }
    if (!authorization.startsWith("Bearer ")) {
      return json({ error: "Administrator sign-in is required." }, 401);
    }

    const token = authorization.slice(7);
    const authClient = createClient(supabaseUrl, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await authClient.auth.getUser(token);
    const user = authData?.user;

    if (authError || !user || user.email?.toLowerCase() !== "hamdmarts.info@gmail.com") {
      return json({ error: "You are not authorised to view customer accounts." }, 403);
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const users: Array<Record<string, unknown>> = [];
    for (let page = 1; page <= 20; page++) {
      const { data, error } = await adminClient.auth.admin.listUsers({
        page,
        perPage: 500,
      });
      if (error) throw error;
      const batch = data.users || [];
      users.push(...batch.filter((customer) => customer.email?.toLowerCase() !== "hamdmarts.info@gmail.com").map((customer) => ({
        id: customer.id,
        email: customer.email || "",
        phone: String(customer.phone || customer.user_metadata?.phone || ""),
        name: String(customer.user_metadata?.full_name || customer.user_metadata?.name || ""),
        created_at: customer.created_at,
        last_sign_in_at: customer.last_sign_in_at || null,
        banned_until: customer.banned_until || null,
      })));
      if (batch.length < 500) break;
    }

    return json({ users, total: users.length });
  } catch (error) {
    console.error("admin-users error:", error);
    return json({ error: "Unable to load customer accounts. Please try again." }, 500);
  }
});
