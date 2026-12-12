import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "https://hamd42.github.io",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (!["GET", "POST"].includes(request.method)) return json({ error: "Method not allowed." }, 405);

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const authorization = request.headers.get("Authorization") || "";
    if (!supabaseUrl || !anonKey || !serviceRoleKey) return json({ error: "Server configuration is incomplete." }, 500);
    if (!authorization.startsWith("Bearer ")) return json({ error: "Administrator sign-in is required." }, 401);

    const authClient = createClient(supabaseUrl, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data: authData, error: authError } = await authClient.auth.getUser(authorization.slice(7));
    const user = authData?.user;
    if (authError || !user || user.email?.toLowerCase() !== "hamdmarts.info@gmail.com") {
      return json({ error: "You are not authorised to manage customer accounts." }, 403);
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey, { auth: { persistSession: false, autoRefreshToken: false } });

    if (request.method === "POST") {
      const body = await request.json().catch(() => ({}));
      const id = String(body.id || "");
      const action = String(body.action || "");
      if (!id) return json({ error: "Customer ID is required." }, 400);
      const { data: targetData, error: targetError } = await adminClient.auth.admin.getUserById(id);
      if (targetError || !targetData?.user) return json({ error: "Customer account not found." }, 404);
      if (targetData.user.email?.toLowerCase() === "hamdmarts.info@gmail.com") return json({ error: "The administrator account cannot be changed here." }, 403);

      if (action === "update_profile") {
        const tags = Array.isArray(body.tags) ? body.tags.map((v: unknown) => String(v).trim()).filter(Boolean).slice(0, 12) : [];
        const notes = String(body.notes || "").slice(0, 2000);
        const metadata = targetData.user.app_metadata || {};
        const { error } = await adminClient.auth.admin.updateUserById(id, {
          app_metadata: { ...metadata, customer_tags: tags, customer_notes: notes },
        });
        if (error) throw error;
        return json({ success: true });
      }
      if (action === "suspend" || action === "restore") {
        const { error } = await adminClient.auth.admin.updateUserById(id, {
          ban_duration: action === "suspend" ? "876000h" : "none",
        });
        if (error) throw error;
        return json({ success: true });
      }
      return json({ error: "Unsupported customer action." }, 400);
    }

    const users: Array<Record<string, unknown>> = [];
    for (let page = 1; page <= 20; page++) {
      const { data, error } = await adminClient.auth.admin.listUsers({ page, perPage: 500 });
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
        tags: Array.isArray(customer.app_metadata?.customer_tags) ? customer.app_metadata.customer_tags : [],
        notes: String(customer.app_metadata?.customer_notes || ""),
        orders: [],
        order_count: 0,
        total_spent: 0,
        last_order_at: null,
      })));
      if (batch.length < 500) break;
    }

    const { data: orderRows, error: ordersError } = await adminClient.from("orders")
      .select("id,customer_id,total,status,created_at,items")
      .not("customer_id", "is", null)
      .order("created_at", { ascending: false })
      .limit(10000);
    if (ordersError) throw ordersError;

    const byId = new Map(users.map((u) => [String(u.id), u]));
    for (const order of orderRows || []) {
      const customer = byId.get(String(order.customer_id));
      if (!customer) continue;
      const current = customer.orders as Array<Record<string, unknown>>;
      current.push({ id: order.id, total: order.total, status: order.status, created_at: order.created_at, items: order.items });
      customer.order_count = Number(customer.order_count || 0) + 1;
      if (order.status !== "cancelled") customer.total_spent = Number(customer.total_spent || 0) + Number(order.total || 0);
      if (!customer.last_order_at) customer.last_order_at = order.created_at;
    }
    return json({ users, total: users.length });
  } catch (error) {
    console.error("admin-users error:", error);
    return json({ error: "Unable to complete the customer request. Please try again." }, 500);
  }
});
