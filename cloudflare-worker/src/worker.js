const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization, Accept, X-Requested-With',
};

const QRIS_CONFIG = {
  merchant_name: 'NSF TOURNAMENT, GAMING',
  nmid: 'ID1025434891731',
  image_url: '/images/scaleverse/qris_merchant.jpg',
  supported_apps: ['GoPay', 'OVO', 'DANA', 'ShopeePay', 'BCA', 'Mandiri', 'BNI', 'BRI'],
};

const ACTIVE_RENTAL_STATUSES = ['pending', 'confirmed', 'active'];

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...CORS_HEADERS,
    },
  });
}

function ok(data, message = null, status = 200, extra = {}) {
  const payload = { success: true };
  if (message) payload.message = message;
  if (data !== undefined) payload.data = data;
  Object.assign(payload, extra);
  return json(payload, status);
}

function err(message, status = 422, errors = null) {
  const payload = { success: false, message };
  if (errors) payload.errors = errors;
  return json(payload, status);
}

async function readBody(request) {
  try {
    const text = await request.text();
    if (!text) return {};
    return JSON.parse(text);
  } catch {
    return {};
  }
}

function slugify(value) {
  return String(value || '')
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

function todayString() {
  return new Date().toISOString().slice(0, 10);
}

function nowIso() {
  return new Date().toISOString();
}

function randomCode(len = 6) {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  const bytes = crypto.getRandomValues(new Uint8Array(len));
  let out = '';
  for (let i = 0; i < len; i++) out += chars[bytes[i] % chars.length];
  return out;
}

function toHex(bytes) {
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

function fromHex(hex) {
  const out = new Uint8Array(hex.length / 2);
  for (let i = 0; i < out.length; i++) {
    out[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  }
  return out;
}

async function sha256Hex(value) {
  const data = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest('SHA-256', data);
  return toHex(new Uint8Array(digest));
}

async function hashPassword(password) {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(password),
    'PBKDF2',
    false,
    ['deriveBits']
  );
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt, iterations: 100000, hash: 'SHA-256' },
    key,
    256
  );
  return `pbkdf2$100000$${toHex(salt)}$${toHex(new Uint8Array(bits))}`;
}

async function verifyPassword(password, stored) {
  if (!stored || typeof stored !== 'string') return false;
  const parts = stored.split('$');
  if (parts.length !== 4 || parts[0] !== 'pbkdf2') return false;
  const iterations = parseInt(parts[1], 10);
  const salt = fromHex(parts[2]);
  const expectedHex = parts[3];

  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(password),
    'PBKDF2',
    false,
    ['deriveBits']
  );
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt, iterations, hash: 'SHA-256' },
    key,
    256
  );
  const actualHex = toHex(new Uint8Array(bits));
  if (actualHex.length !== expectedHex.length) return false;
  let diff = 0;
  for (let i = 0; i < actualHex.length; i++) {
    diff |= actualHex.charCodeAt(i) ^ expectedHex.charCodeAt(i);
  }
  return diff === 0;
}

async function issueToken(env, userId, deviceName = 'scaleverse-flutter') {
  const plainToken = `${toHex(crypto.getRandomValues(new Uint8Array(24)))}`;
  const tokenHash = await sha256Hex(plainToken);
  await env.DB.prepare(
    'INSERT INTO personal_access_tokens (user_id, name, token_hash, created_at) VALUES (?, ?, ?, ?)'
  )
    .bind(userId, deviceName, tokenHash, nowIso())
    .run();
  return plainToken;
}

async function authenticate(request, env) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) return null;
  const rawToken = header.slice(7).trim();
  if (!rawToken) return null;
  const tokenHash = await sha256Hex(rawToken);
  const row = await env.DB.prepare(
    `SELECT u.id, u.role_id, u.name, u.email, u.phone, u.avatar_url, u.is_active,
            r.name AS role_name, r.display_name AS role_display_name, t.id AS token_id
     FROM personal_access_tokens t
     JOIN users u ON u.id = t.user_id
     JOIN roles r ON r.id = u.role_id
     WHERE t.token_hash = ?`
  )
    .bind(tokenHash)
    .first();
  if (!row || Number(row.is_active) !== 1) return null;
  await env.DB.prepare('UPDATE personal_access_tokens SET last_used_at = ? WHERE id = ?')
    .bind(nowIso(), row.token_id)
    .run();
  return row;
}

function isAdminUser(user) {
  return user && (user.role_name === 'super_admin' || user.role_name === 'admin');
}

function formatUser(u) {
  return {
    id: Number(u.id),
    name: u.name,
    email: u.email,
    phone: u.phone ?? null,
    avatar_url: u.avatar_url ?? null,
    is_active: Boolean(u.is_active),
    role: {
      name: u.role_name,
      display_name: u.role_display_name,
    },
  };
}

function formatCategory(c) {
  const out = {
    id: Number(c.id),
    name: c.name,
    slug: c.slug,
    description: c.description ?? null,
    image_url: c.image_url ?? null,
    is_active: Boolean(c.is_active),
  };
  if (c.products_count !== undefined && c.products_count !== null) {
    out.products_count = Number(c.products_count);
  }
  return out;
}

async function hydrateProducts(env, rows) {
  if (!rows.length) return [];
  const ids = rows.map((r) => Number(r.id));
  const catIds = [...new Set(rows.map((r) => Number(r.category_id)).filter(Boolean))];
  const imgRes = await env.DB.prepare(
    `SELECT * FROM product_images WHERE product_id IN (${ids.map(() => '?').join(',')}) ORDER BY is_primary DESC, sort_order ASC, id ASC`
  )
    .bind(...ids)
    .all();
  const catRes = catIds.length
    ? await env.DB.prepare(`SELECT * FROM categories WHERE id IN (${catIds.map(() => '?').join(',')})`)
        .bind(...catIds)
        .all()
    : { results: [] };

  const imgMap = new Map();
  for (const im of imgRes.results || []) {
    const pid = Number(im.product_id);
    if (!imgMap.has(pid)) imgMap.set(pid, []);
    imgMap.get(pid).push({
      id: Number(im.id),
      image_url: im.image_url,
      is_primary: Boolean(im.is_primary),
    });
  }
  const catMap = new Map((catRes.results || []).map((c) => [Number(c.id), formatCategory(c)]));

  return rows.map((p) => {
    const imgs = imgMap.get(Number(p.id)) || [];
    const price = Number(p.price);
    const compare = p.compare_at_price != null ? Number(p.compare_at_price) : null;
    const discountPercent =
      compare && compare > price ? Math.round(((compare - price) / compare) * 100) : null;
    const stock = Number(p.stock ?? 0);
    const threshold = Number(p.low_stock_threshold ?? 5);
    return {
      id: Number(p.id),
      category_id: p.category_id != null ? Number(p.category_id) : null,
      sub_category: p.sub_category ?? null,
      name: p.name,
      slug: p.slug,
      sku: p.sku,
      series: p.series ?? null,
      manufacturer: p.manufacturer ?? null,
      scale: p.scale ?? null,
      product_type: p.product_type ?? 'anime_figure',
      tags: parseTagsJson(p.tags),
      description: p.description ?? null,
      price,
      compare_at_price: compare,
      discount_percent: discountPercent,
      stock,
      sales_count: Number(p.sales_count ?? 0),
      low_stock_threshold: threshold,
      is_featured: Boolean(p.is_featured),
      is_active: Boolean(p.is_active),
      is_low_stock: stock <= threshold,
      primary_image_url: imgs[0]?.image_url ?? null,
      images: imgs,
      category: catMap.get(Number(p.category_id)) ?? null,
    };
  });
}

async function hydratePackages(env, rows) {
  if (!rows.length) return [];
  const ids = rows.map((r) => Number(r.id));
  const catIds = [...new Set(rows.map((r) => Number(r.category_id)).filter(Boolean))];
  const compRes = await env.DB.prepare(
    `SELECT * FROM package_components WHERE package_id IN (${ids.map(() => '?').join(',')}) ORDER BY id ASC`
  )
    .bind(...ids)
    .all();
  const catRes = catIds.length
    ? await env.DB.prepare(`SELECT * FROM categories WHERE id IN (${catIds.map(() => '?').join(',')})`)
        .bind(...catIds)
        .all()
    : { results: [] };

  const compMap = new Map();
  for (const c of compRes.results || []) {
    const pid = Number(c.package_id);
    if (!compMap.has(pid)) compMap.set(pid, []);
    compMap.get(pid).push({
      id: Number(c.id),
      product_id: c.product_id != null ? Number(c.product_id) : null,
      component_name: c.component_name,
      component_type: c.component_type,
      quantity: Number(c.quantity ?? 1),
    });
  }
  const catMap = new Map((catRes.results || []).map((c) => [Number(c.id), formatCategory(c)]));

  return rows.map((pkg) => {
    const price = Number(pkg.price);
    const compare = pkg.compare_at_price != null ? Number(pkg.compare_at_price) : null;
    const discountPercent =
      compare && compare > price ? Math.round(((compare - price) / compare) * 100) : null;
    return {
      id: Number(pkg.id),
      category_id: pkg.category_id != null ? Number(pkg.category_id) : null,
      name: pkg.name,
      slug: pkg.slug,
      sku: pkg.sku,
      package_type: pkg.package_type ?? 'character_diorama',
      description: pkg.description ?? null,
      image_url: pkg.image_url ?? null,
      price,
      compare_at_price: compare,
      discount_percent: discountPercent,
      stock: Number(pkg.stock ?? 0),
      availability_status: pkg.availability_status ?? 'ready_stock',
      preorder_estimate: pkg.preorder_estimate ?? null,
      is_featured: Boolean(pkg.is_featured),
      is_active: Boolean(pkg.is_active),
      category: catMap.get(Number(pkg.category_id)) ?? null,
      components: compMap.get(Number(pkg.id)) || [],
    };
  });
}

async function getBookedUnits(env, itemId, startDate, endDate, excludeBookingId = null) {
  let sql = `SELECT COALESCE(SUM(quantity), 0) AS reserved
             FROM rental_bookings
             WHERE rental_item_id = ?
               AND status IN ('pending', 'confirmed', 'active')
               AND start_date <= ?
               AND end_date >= ?`;
  const params = [itemId, endDate, startDate];
  if (excludeBookingId) {
    sql += ' AND id != ?';
    params.push(excludeBookingId);
  }
  const row = await env.DB.prepare(sql).bind(...params).first();
  return Number(row?.reserved ?? 0);
}

async function hydrateRentals(env, rows) {
  if (!rows.length) return [];
  const today = todayString();
  const catIds = [...new Set(rows.map((r) => Number(r.category_id)).filter(Boolean))];
  const catRes = catIds.length
    ? await env.DB.prepare(`SELECT * FROM categories WHERE id IN (${catIds.map(() => '?').join(',')})`)
        .bind(...catIds)
        .all()
    : { results: [] };
  const catMap = new Map((catRes.results || []).map((c) => [Number(c.id), formatCategory(c)]));

  const out = [];
  for (const r of rows) {
    const reservedToday = await getBookedUnits(env, Number(r.id), today, today);
    const totalUnits = Number(r.total_units ?? 1);
    out.push({
      id: Number(r.id),
      category_id: r.category_id != null ? Number(r.category_id) : null,
      name: r.name,
      slug: r.slug,
      sku: r.sku,
      series: r.series ?? null,
      scale: r.scale ?? null,
      description: r.description ?? null,
      image_url: r.image_url ?? null,
      daily_rate: Number(r.daily_rate),
      deposit_amount: Number(r.deposit_amount ?? 0),
      total_units: totalUnits,
      available_units_today: Math.max(0, totalUnits - reservedToday),
      is_featured: Boolean(r.is_featured),
      is_active: Boolean(r.is_active),
      category: catMap.get(Number(r.category_id)) ?? null,
    });
  }
  return out;
}

async function hydrateRentalBookings(env, rows) {
  if (!rows.length) return [];
  const itemIds = [...new Set(rows.map((r) => Number(r.rental_item_id)).filter(Boolean))];
  const userIds = [...new Set(rows.map((r) => Number(r.user_id)).filter(Boolean))];
  const itemRes = itemIds.length
    ? await env.DB.prepare(`SELECT id, name, image_url, scale FROM rental_items WHERE id IN (${itemIds.map(() => '?').join(',')})`)
        .bind(...itemIds)
        .all()
    : { results: [] };
  const userRes = userIds.length
    ? await env.DB.prepare(`SELECT id, name, email FROM users WHERE id IN (${userIds.map(() => '?').join(',')})`)
        .bind(...userIds)
        .all()
    : { results: [] };
  const itemMap = new Map((itemRes.results || []).map((i) => [Number(i.id), i]));
  const userMap = new Map((userRes.results || []).map((u) => [Number(u.id), u]));

  return rows.map((b) => {
    const item = itemMap.get(Number(b.rental_item_id));
    const user = userMap.get(Number(b.user_id));
    return {
      id: Number(b.id),
      booking_number: b.booking_number,
      quantity: Number(b.quantity),
      start_date: b.start_date,
      end_date: b.end_date,
      duration_days: Number(b.duration_days),
      daily_rate: Number(b.daily_rate),
      deposit_amount: Number(b.deposit_amount ?? 0),
      total_cost: Number(b.total_cost),
      payment_method: b.payment_method ?? 'qris',
      payment_status: b.payment_status ?? 'pending',
      payment_reference: b.payment_reference ?? null,
      payment_proof_image: b.payment_proof_image ?? null,
      payment_confirmed_at: b.payment_confirmed_at ?? null,
      status: b.status ?? 'pending',
      customer_name: b.customer_name,
      customer_phone: b.customer_phone,
      shipping_address: b.shipping_address,
      notes: b.notes ?? null,
      admin_notes: b.admin_notes ?? null,
      rental_item: item
        ? {
            id: Number(item.id),
            name: item.name,
            image_url: item.image_url ?? null,
            scale: item.scale ?? null,
          }
        : null,
      customer: user ? { id: Number(user.id), name: user.name, email: user.email } : null,
      created_at: b.created_at ?? null,
    };
  });
}

async function hydrateOrders(env, rows) {
  if (!rows.length) return [];
  const ids = rows.map((r) => Number(r.id));
  const userIds = [...new Set(rows.map((r) => Number(r.user_id)).filter(Boolean))];
  const itemsRes = await env.DB.prepare(
    `SELECT * FROM order_items WHERE order_id IN (${ids.map(() => '?').join(',')}) ORDER BY id ASC`
  )
    .bind(...ids)
    .all();
  const userRes = userIds.length
    ? await env.DB.prepare(`SELECT id, name, email, phone FROM users WHERE id IN (${userIds.map(() => '?').join(',')})`)
        .bind(...userIds)
        .all()
    : { results: [] };

  const itemMap = new Map();
  for (const it of itemsRes.results || []) {
    const oid = Number(it.order_id);
    if (!itemMap.has(oid)) itemMap.set(oid, []);
    itemMap.get(oid).push({
      id: Number(it.id),
      item_type: it.item_type ?? 'product',
      product_name: it.product_name,
      product_sku: it.product_sku ?? null,
      quantity: Number(it.quantity),
      unit_price: Number(it.unit_price),
      subtotal: Number(it.subtotal),
    });
  }
  const userMap = new Map((userRes.results || []).map((u) => [Number(u.id), u]));

  return rows.map((o) => {
    const items = itemMap.get(Number(o.id)) || [];
    const u = userMap.get(Number(o.user_id));
    const itemCount = items.reduce((s, it) => s + it.quantity, 0);
    return {
      id: Number(o.id),
      order_number: o.order_number,
      customer_name: o.customer_name ?? u?.name ?? 'Customer',
      customer_email: o.customer_email ?? u?.email ?? null,
      customer_phone: o.customer_phone ?? u?.phone ?? null,
      customer: {
        id: u ? Number(u.id) : Number(o.user_id),
        name: o.customer_name ?? u?.name ?? 'Customer',
        email: o.customer_email ?? u?.email ?? null,
        phone: o.customer_phone ?? u?.phone ?? null,
      },
      shipping_address: o.shipping_address ?? null,
      shipping_city: o.shipping_city ?? null,
      shipping_province: o.shipping_province ?? null,
      shipping_postal_code: o.shipping_postal_code ?? null,
      shipping_courier: o.shipping_courier ?? null,
      shipping_service: o.shipping_service ?? null,
      tracking_number: o.tracking_number ?? null,
      shipped_at: o.shipped_at ?? null,
      coupon_code: o.coupon_code ?? null,
      discount_amount: Number(o.discount_amount ?? 0),
      payment_method: o.payment_method ?? 'bank_transfer',
      payment_status: o.payment_status ?? 'pending',
      payment_reference: o.payment_reference ?? null,
      payment_proof_image: o.payment_proof_image ?? null,
      payment_confirmed_at: o.payment_confirmed_at ?? null,
      status: o.status ?? 'pending',
      subtotal: Number(o.subtotal ?? o.total_amount ?? 0),
      shipping_cost: Number(o.shipping_cost ?? 0),
      total_amount: Number(o.total_amount),
      notes: o.notes ?? null,
      item_count: itemCount,
      items,
      created_at: o.created_at ?? null,
    };
  });
}

async function getOrCreateActiveCart(env, userId) {
  let cart = await env.DB.prepare(
    "SELECT * FROM carts WHERE user_id = ? AND status = 'active' ORDER BY id DESC LIMIT 1"
  )
    .bind(userId)
    .first();
  if (!cart) {
    const ts = nowIso();
    const res = await env.DB.prepare(
      "INSERT INTO carts (user_id, status, created_at, updated_at) VALUES (?, 'active', ?, ?)"
    )
      .bind(userId, ts, ts)
      .run();
    cart = await env.DB.prepare('SELECT * FROM carts WHERE id = ?')
      .bind(res.meta.last_row_id)
      .first();
  }
  return cart;
}

async function buildCartPayload(env, userId) {
  const cart = await getOrCreateActiveCart(env, userId);
  const prodItemsRes = await env.DB.prepare(
    `SELECT ci.id, ci.product_id, ci.quantity, ci.unit_price,
            p.slug, p.name, p.sku, p.stock, p.price AS current_price,
            (SELECT image_url FROM product_images pi WHERE pi.product_id = p.id ORDER BY pi.is_primary DESC, pi.sort_order ASC LIMIT 1) AS image_url
     FROM cart_items ci
     JOIN products p ON p.id = ci.product_id
     WHERE ci.cart_id = ?`
  )
    .bind(cart.id)
    .all();

  const pkgItemsRes = await env.DB.prepare(
    `SELECT cpi.id, cpi.package_id, cpi.quantity, cpi.unit_price,
            pkg.slug, pkg.name, pkg.sku, pkg.image_url, pkg.stock, pkg.availability_status, pkg.price AS current_price
     FROM cart_package_items cpi
     JOIN packages pkg ON pkg.id = cpi.package_id
     WHERE cpi.cart_id = ?`
  )
    .bind(cart.id)
    .all();

  const items = [];
  for (const row of prodItemsRes.results || []) {
    const price = Number(row.current_price ?? row.unit_price);
    const qty = Number(row.quantity);
    items.push({
      id: Number(row.id),
      item_type: 'product',
      ref_id: Number(row.product_id),
      slug: row.slug,
      name: row.name,
      sku: row.sku,
      image_url: row.image_url ?? null,
      unit_price: price,
      quantity: qty,
      subtotal: Math.round(price * qty * 100) / 100,
      available_stock: Number(row.stock ?? 0),
      availability_status: null,
    });
  }
  for (const row of pkgItemsRes.results || []) {
    const price = Number(row.current_price ?? row.unit_price);
    const qty = Number(row.quantity);
    items.push({
      id: Number(row.id),
      item_type: 'package',
      ref_id: Number(row.package_id),
      slug: row.slug,
      name: row.name,
      sku: row.sku,
      image_url: row.image_url ?? null,
      unit_price: price,
      quantity: qty,
      subtotal: Math.round(price * qty * 100) / 100,
      available_stock: Number(row.stock ?? 0),
      availability_status: row.availability_status ?? 'ready_stock',
    });
  }

  const itemCount = items.reduce((sum, i) => sum + i.quantity, 0);
  const subtotal = Math.round(items.reduce((sum, i) => sum + i.subtotal, 0) * 100) / 100;
  return {
    cart_id: Number(cart.id),
    status: cart.status,
    items,
    item_count: itemCount,
    subtotal,
    total: subtotal,
  };
}

async function logActivity(env, adminId, action, subjectType, subjectId, description, oldVals = null, newVals = null, request = null) {
  const ip = request?.headers.get('CF-Connecting-IP') || request?.headers.get('X-Forwarded-For') || null;
  await env.DB.prepare(
    'INSERT INTO admin_activity_logs (admin_id, action, subject_type, subject_id, description, old_values, new_values, ip_address, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
  )
    .bind(
      adminId ?? null,
      action,
      subjectType ?? null,
      subjectId ?? null,
      description,
      oldVals ? JSON.stringify(oldVals) : null,
      newVals ? JSON.stringify(newVals) : null,
      ip,
      nowIso()
    )
    .run();
}

function zoneMultiplierForProvince(province) {
  const p = String(province || '').trim().toLowerCase();
  if (!p || p.includes('jakarta') || p.includes('banten') || p.includes('jawa barat')) return 0;
  if (p.includes('jawa') || p.includes('yogyakarta')) return 1;
  if (p.includes('bali') || p.includes('sumatera') || p.includes('lampung')) return 2;
  return 3;
}

function getShippingRates(province) {
  const zone = zoneMultiplierForProvince(province);
  return [
    {
      courier: 'JNE',
      service: 'REG',
      label: 'JNE Reguler (2–4 hari)',
      estimated_days: '2–4 hari',
      cost: 18000 + zone * 9000,
    },
    {
      courier: 'JNE',
      service: 'YES',
      label: 'JNE YES (1–2 hari)',
      estimated_days: '1–2 hari',
      cost: 32000 + zone * 12000,
    },
    {
      courier: 'J&T',
      service: 'EZ',
      label: 'J&T Express EZ (2–3 hari)',
      estimated_days: '2–3 hari',
      cost: 19000 + zone * 8500,
    },
    {
      courier: 'SiCepat',
      service: 'BEST',
      label: 'SiCepat BEST (1–2 hari)',
      estimated_days: '1–2 hari',
      cost: 24000 + zone * 9500,
    },
    {
      courier: 'Studio Pickup',
      service: 'PICKUP',
      label: 'Ambil Langsung di ScaleVerse Studio (Gratis)',
      estimated_days: 'Hari yang sama',
      cost: 0,
    },
  ];
}

function resolveShippingRate(province, courier, service) {
  if (!courier && !service) return null;
  const c = String(courier || '').trim().toLowerCase();
  const s = String(service || '').trim().toLowerCase();
  return (
    getShippingRates(province).find(
      (opt) => (c === '' || opt.courier.toLowerCase() === c) && (s === '' || opt.service.toLowerCase() === s)
    ) || null
  );
}

function computeCouponDiscount(coupon, subtotal) {
  const sub = Number(subtotal || 0);
  if (coupon.discount_type === 'percent') {
    const raw = Math.round(sub * (Number(coupon.discount_value) / 100) * 100) / 100;
    if (coupon.max_discount_amount != null) {
      return Math.min(raw, Number(coupon.max_discount_amount), sub);
    }
    return Math.min(raw, sub);
  }
  return Math.min(Number(coupon.discount_value), sub);
}

function sanitizeProofImage(raw) {
  if (!raw || typeof raw !== 'string') return null;
  const trimmed = raw.trim();
  if (!trimmed.startsWith('data:image/') || trimmed.length > 650000) return null;
  return trimmed;
}

async function notifyUser(env, userId, type, title, message, referenceType = null, referenceId = null) {
  if (!userId) return;
  const ts = nowIso();
  await env.DB.prepare(
    'INSERT INTO app_notifications (user_id, type, title, message, reference_type, reference_id, is_read, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?)'
  )
    .bind(userId, type, title, message, referenceType, referenceId, ts, ts)
    .run();
}

async function notifyAdmins(env, type, title, message, referenceType = null, referenceId = null) {
  const admins =
    (
      await env.DB.prepare(
        "SELECT u.id FROM users u JOIN roles r ON r.id = u.role_id WHERE r.name IN ('super_admin', 'admin')"
      ).all()
    ).results || [];
  if (!admins.length) return;
  const ts = nowIso();
  await env.DB.batch(
    admins.map((a) =>
      env.DB.prepare(
        'INSERT INTO app_notifications (user_id, type, title, message, reference_type, reference_id, is_read, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?)'
      ).bind(a.id, type, title, message, referenceType, referenceId, ts, ts)
    )
  );
}

const FYP_EVENT_WEIGHTS = { purchase: 5.0, cart: 4.0, search: 3.0, view: 2.0 };
const FYP_LAMBDA = 0.05;
const FYP_COMPLEMENTARY_SLUGS = {
  'scale-figures': ['miniature-diorama', 'merchandise', 'custom-miniature'],
  'action-figures': ['miniature-diorama', 'custom-miniature', 'merchandise'],
  nendoroid: ['miniature-diorama', 'merchandise', 'scale-figures'],
  diecast: ['miniature-diorama', 'merchandise', 'action-figures'],
  'miniature-diorama': ['scale-figures', 'action-figures', 'merchandise'],
  'custom-miniature': ['miniature-diorama', 'scale-figures', 'merchandise'],
  merchandise: ['scale-figures', 'miniature-diorama', 'nendoroid'],
};

function parseTagsJson(raw) {
  if (!raw) return [];
  if (Array.isArray(raw)) return raw.map((x) => String(x).toLowerCase());
  try {
    const parsed = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed.map((x) => String(x).toLowerCase()) : [];
  } catch {
    return [];
  }
}

function tokenizeWords(text) {
  if (!text) return [];
  return String(text)
    .toLowerCase()
    .split(/[\s,/—-]+/)
    .map((w) => w.trim())
    .filter((w) => w.length >= 2);
}

function getProductTokens(p) {
  const set = new Set();
  for (const t of parseTagsJson(p.tags)) {
    for (const w of tokenizeWords(t)) set.add(w);
  }
  for (const w of tokenizeWords([p.name, p.series, p.manufacturer, p.sub_category, p.category?.name].filter(Boolean).join(' '))) {
    set.add(w);
  }
  return set;
}

async function trackInteraction(env, data, authUser = null) {
  const eventType = String(data.event_type || '').trim();
  if (!FYP_EVENT_WEIGHTS[eventType]) return null;

  const rawUserId = data.user_id ?? null;
  let resolvedUserId = authUser ? Number(authUser.id) : /^\d+$/.test(String(rawUserId || '')) ? Number(rawUserId) : null;
  let sessionId = data.session_id ? String(data.session_id).trim() : null;
  if (!sessionId && rawUserId != null && !/^\d+$/.test(String(rawUserId))) {
    sessionId = String(rawUserId).trim();
  }

  const productId = data.product_id ? Number(data.product_id) : null;
  let categoryId = data.category_id ? Number(data.category_id) : null;
  let searchQuery = data.search_query ? String(data.search_query).trim() : null;
  if (searchQuery === '') searchQuery = null;

  if (productId && !categoryId) {
    const pRow = await env.DB.prepare('SELECT category_id FROM products WHERE id = ?').bind(productId).first();
    if (pRow) categoryId = Number(pRow.category_id);
  }
  if (!categoryId && searchQuery) {
    const qLike = `%${searchQuery.toLowerCase()}%`;
    const m = await env.DB.prepare(
      'SELECT category_id FROM products WHERE is_active = 1 AND (LOWER(name) LIKE ? OR LOWER(series) LIKE ? OR LOWER(tags) LIKE ?) ORDER BY sales_count DESC LIMIT 1'
    )
      .bind(qLike, qLike, qLike)
      .first();
    if (m) categoryId = Number(m.category_id);
  }

  const ts = data.created_at || nowIso();
  const ins = await env.DB.prepare(
    'INSERT INTO user_interactions (user_id, session_id, product_id, category_id, search_query, event_type, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)'
  )
    .bind(resolvedUserId, sessionId, productId, categoryId, searchQuery, eventType, ts)
    .run();

  return {
    id: ins.meta.last_row_id,
    event_type: eventType,
    product_id: productId,
    category_id: categoryId,
    search_query: searchQuery,
  };
}

async function mergeGuestInteractions(env, sessionId, userId) {
  const sid = String(sessionId || '').trim();
  if (!sid || !userId) return;
  await env.DB.prepare('UPDATE user_interactions SET user_id = ? WHERE session_id = ? AND user_id IS NULL')
    .bind(Number(userId), sid)
    .run();
}

function formatFypItem(prod, score, matchReason, blendBucket) {
  return {
    ...prod,
    product_id: prod.id,
    title: prod.name,
    relevance_score: Math.round(score * 100) / 100,
    match_reason: matchReason,
    blend_bucket: blendBucket,
  };
}

async function computeFypRecommendations(env, userId, sessionId, page = 1, limit = 20) {
  page = Math.max(1, page);
  limit = Math.max(1, Math.min(50, limit));

  let interactions = [];
  const sid = sessionId ? String(sessionId).trim() : '';
  if (userId || sid) {
    const clauses = [];
    const params = [];
    if (userId) {
      clauses.push('ui.user_id = ?');
      params.push(Number(userId));
    }
    if (sid) {
      clauses.push('ui.session_id = ?');
      params.push(sid);
    }
    const res = await env.DB.prepare(
      `SELECT ui.*, p.category_id AS prod_cat_id, p.sub_category AS prod_sub_cat, p.tags AS prod_tags, p.price AS prod_price,
              c.name AS cat_name, c.slug AS cat_slug, pc.name AS prod_cat_name, pc.slug AS prod_cat_slug
       FROM user_interactions ui
       LEFT JOIN products p ON p.id = ui.product_id
       LEFT JOIN categories c ON c.id = ui.category_id
       LEFT JOIN categories pc ON pc.id = p.category_id
       WHERE (${clauses.join(' OR ')})
       ORDER BY ui.created_at DESC, ui.id DESC
       LIMIT 20`
    )
      .bind(...params)
      .all();
    interactions = res.results || [];
  }

  // Strictly filter out-of-stock products before scoring
  const prodRows =
    (
      await env.DB.prepare(
        `SELECT p.*, COALESCE((SELECT AVG(r.rating) FROM product_reviews r WHERE r.product_id = p.id), 4.5) AS avg_rating
         FROM products p
         WHERE p.is_active = 1 AND p.stock > 0`
      ).all()
    ).results || [];

  const avgMap = new Map(prodRows.map((r) => [Number(r.id), Number(r.avg_rating ?? 4.5)]));
  const candidates = await hydrateProducts(env, prodRows);

  // Cold Start Fallback
  if (!interactions.length) {
    const sorted = [...candidates].sort((a, b) => {
      const sa = a.sales_count + (a.is_featured ? 30 : 0) + (avgMap.get(a.id) ?? 4.5) * 10;
      const sb = b.sales_count + (b.is_featured ? 30 : 0) + (avgMap.get(b.id) ?? 4.5) * 10;
      return sb - sa;
    });
    const total = sorted.length;
    const slice = sorted
      .slice((page - 1) * limit, page * limit)
      .map((p) => formatFypItem(p, Math.min(5.0, Math.log10(Math.max(1, p.sales_count + 1)) * 1.5), 'trending_popular', 'discovery'));

    return {
      dominant_intent: {
        category: null,
        category_slug: null,
        last_keywords: [],
        is_cold_start: true,
        interactions_analyzed: 0,
      },
      meta: paginateMeta(total, page, limit),
      data: slice,
    };
  }

  const nowMs = Date.now();
  const catScores = new Map();
  const catInfo = new Map();
  const lastKeywords = [];

  for (const h of interactions) {
    const wEvent = FYP_EVENT_WEIGHTS[h.event_type] ?? 1.0;
    const tsMs = Date.parse(h.created_at) || nowMs;
    const deltaHours = Math.max(0, (nowMs - tsMs) / 3600000);
    const wTime = Math.exp(-FYP_LAMBDA * deltaHours);

    const cid = h.category_id ? Number(h.category_id) : h.prod_cat_id ? Number(h.prod_cat_id) : null;
    if (cid) {
      catScores.set(cid, (catScores.get(cid) ?? 0) + wEvent * wTime);
      if (!catInfo.has(cid)) {
        const name = h.cat_name || h.prod_cat_name;
        const slug = h.cat_slug || h.prod_cat_slug;
        if (name && slug) catInfo.set(cid, { name, slug });
      }
    }
    if (h.search_query && lastKeywords.length < 5) {
      const q = String(h.search_query).trim().toLowerCase();
      if (q && !lastKeywords.includes(q)) lastKeywords.push(q);
    }
  }

  let dominantCategoryId = null;
  let bestCatScore = -1;
  for (const [cid, sc] of catScores.entries()) {
    if (sc > bestCatScore) {
      bestCatScore = sc;
      dominantCategoryId = cid;
    }
  }
  let domMeta = dominantCategoryId ? catInfo.get(dominantCategoryId) || null : null;
  if (dominantCategoryId && !domMeta) {
    const cr = await env.DB.prepare('SELECT name, slug FROM categories WHERE id = ?').bind(dominantCategoryId).first();
    if (cr) domMeta = { name: cr.name, slug: cr.slug };
  }

  const scored = candidates.map((p) => {
    const pTokens = getProductTokens(p);
    let score = 0;
    let bestContrib = -1;
    let bestEvent = 'view';
    let hasKeywordMatch = false;

    for (const h of interactions) {
      const wEvent = FYP_EVENT_WEIGHTS[h.event_type] ?? 1.0;
      const tsMs = Date.parse(h.created_at) || nowMs;
      const deltaHours = Math.max(0, (nowMs - tsMs) / 3600000);
      const wTime = Math.exp(-FYP_LAMBDA * deltaHours);

      let sim = 0;
      const hCatId = h.category_id ? Number(h.category_id) : h.prod_cat_id ? Number(h.prod_cat_id) : null;

      if (h.prod_sub_cat && p.sub_category && h.prod_sub_cat === p.sub_category) {
        sim += 3.0;
      }
      if (hCatId && Number(p.category_id) === hCatId) {
        sim += 2.0;
      }

      const hTokens = new Set();
      for (const w of tokenizeWords(h.search_query)) hTokens.add(w);
      for (const t of parseTagsJson(h.prod_tags)) {
        for (const w of tokenizeWords(t)) hTokens.add(w);
      }
      if (hTokens.size > 0) {
        let overlap = 0;
        for (const w of hTokens) {
          if (pTokens.has(w)) overlap++;
        }
        if (overlap > 0) {
          sim += 1.5 * overlap;
          if (h.event_type === 'search') hasKeywordMatch = true;
        }
      }

      if (h.prod_price != null && Number(h.prod_price) > 0) {
        const hp = Number(h.prod_price);
        if (Math.abs(p.price - hp) <= 0.3 * hp) sim += 1.0;
      }

      const contrib = wEvent * wTime * sim;
      score += contrib;
      if (contrib > bestContrib && sim > 0) {
        bestContrib = contrib;
        bestEvent = h.event_type;
      }
    }

    const avgR = avgMap.get(p.id) ?? 4.5;
    score += Math.min(1.5, Math.log10(Math.max(1, p.sales_count + 1)) * 0.45 + (avgR / 5.0) * 0.45);

    const reasonMap = {
      purchase: 'recent_purchase_category',
      cart: 'recent_cart_interest',
      search: 'recent_search_match',
      view: 'recent_view_similarity',
    };
    return {
      product: p,
      score: Math.round(score * 100) / 100,
      matchReason: reasonMap[bestEvent] || 'recent_view_similarity',
      hasKeywordMatch,
    };
  });

  const domSlug = domMeta?.slug ?? null;
  const compSlugs = FYP_COMPLEMENTARY_SLUGS[domSlug] || ['miniature-diorama', 'merchandise'];

  const dominantPool = scored
    .filter((e) => (dominantCategoryId && Number(e.product.category_id) === dominantCategoryId) || e.hasKeywordMatch)
    .sort((a, b) => b.score - a.score);
  const dominantIds = new Set(dominantPool.map((e) => e.product.id));

  const complementaryPool = scored
    .filter((e) => !dominantIds.has(e.product.id) && compSlugs.includes(e.product.category?.slug))
    .sort((a, b) => b.score - a.score);
  const usedIds = new Set([...dominantIds, ...complementaryPool.map((e) => e.product.id)]);

  const discoveryPool = scored
    .filter((e) => !usedIds.has(e.product.id))
    .sort((a, b) => b.product.sales_count * 100 + b.score - (a.product.sales_count * 100 + a.score));

  const blended = [];
  let di = 0;
  let ci = 0;
  let xi = 0;
  const dTarget = Math.max(1, Math.round(limit * 0.7));
  const cTarget = Math.max(1, Math.round(limit * 0.2));
  const xTarget = Math.max(1, limit - dTarget - cTarget);

  while (di < dominantPool.length || ci < complementaryPool.length || xi < discoveryPool.length) {
    const win = [];
    for (let k = 0; k < dTarget && di < dominantPool.length; k++) {
      const e = dominantPool[di++];
      win.push(formatFypItem(e.product, e.score, e.matchReason, 'dominant'));
    }
    for (let k = 0; k < cTarget && ci < complementaryPool.length; k++) {
      const e = complementaryPool[ci++];
      win.push(formatFypItem(e.product, e.score, 'complementary_cross_sell', 'complementary'));
    }
    for (let k = 0; k < xTarget && xi < discoveryPool.length; k++) {
      const e = discoveryPool[xi++];
      win.push(formatFypItem(e.product, e.score, 'global_discovery', 'discovery'));
    }
    while (win.length < limit) {
      if (di < dominantPool.length) {
        const e = dominantPool[di++];
        win.push(formatFypItem(e.product, e.score, e.matchReason, 'dominant'));
      } else if (ci < complementaryPool.length) {
        const e = complementaryPool[ci++];
        win.push(formatFypItem(e.product, e.score, 'complementary_cross_sell', 'complementary'));
      } else if (xi < discoveryPool.length) {
        const e = discoveryPool[xi++];
        win.push(formatFypItem(e.product, e.score, 'global_discovery', 'discovery'));
      } else {
        break;
      }
    }
    if (!win.length) break;
    blended.push(...win);
  }

  return {
    dominant_intent: {
      category: domMeta?.name ?? null,
      category_slug: domSlug,
      last_keywords: lastKeywords,
      is_cold_start: false,
      interactions_analyzed: interactions.length,
    },
    meta: paginateMeta(blended.length, page, limit),
    data: blended.slice((page - 1) * limit, page * limit),
  };
}

function calcDaysInclusive(startStr, endStr) {
  const s = new Date(`${startStr}T00:00:00Z`);
  const e = new Date(`${endStr}T00:00:00Z`);
  if (Number.isNaN(s.getTime()) || Number.isNaN(e.getTime()) || e < s) return null;
  return Math.floor((e.getTime() - s.getTime()) / 86400000) + 1;
}

function paginateMeta(total, page, perPage) {
  return {
    current_page: page,
    last_page: Math.max(1, Math.ceil(total / perPage)),
    per_page: perPage,
    total,
  };
}

async function handleApi(request, env, url) {
  if (request.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }

  const path = url.pathname.replace(/^\/api\/v1/, '') || '/';
  const method = request.method;
  const qs = url.searchParams;

  // 1. Public Health & QRIS
  if (method === 'GET' && path === '/health') {
    return ok(
      { app: 'Cloudflare Worker + D1', tagline: 'Collect Your Universe.', api_version: 'v1', timestamp: nowIso() },
      'Scaleverse Studio API is operational.'
    );
  }
  if (method === 'GET' && path === '/payment/qris') {
    return ok(QRIS_CONFIG);
  }

  if (method === 'GET' && path === '/shipping/rates') {
    return ok(getShippingRates(qs.get('province')));
  }

  if (method === 'GET' && path === '/coupons') {
    const rows = (
      await env.DB.prepare(
        "SELECT code, title, discount_type, discount_value, min_order_amount, max_discount_amount, expires_at FROM coupons WHERE is_active = 1 ORDER BY min_order_amount ASC"
      ).all()
    ).results || [];
    const now = Date.now();
    const active = rows
      .filter((c) => !c.expires_at || Date.parse(c.expires_at) > now)
      .map((c) => ({
        code: c.code,
        title: c.title,
        discount_type: c.discount_type,
        discount_value: Number(c.discount_value),
        min_order_amount: Number(c.min_order_amount ?? 0),
        max_discount_amount: c.max_discount_amount != null ? Number(c.max_discount_amount) : null,
      }));
    return ok(active);
  }

  // Personalized Recommendation Engine (FYP / For You Feed)
  if (method === 'POST' && path === '/interactions') {
    const body = await readBody(request);
    if (!FYP_EVENT_WEIGHTS[String(body.event_type || '').trim()]) {
      return err('event_type must be one of search, view, cart, purchase.', 422);
    }
    const authUser = await authenticate(request, env);
    if (!body.session_id && request.headers.get('X-Device-Id')) {
      body.session_id = request.headers.get('X-Device-Id');
    }
    const created = await trackInteraction(env, body, authUser);
    return ok(created, 'Interaction recorded.', 201);
  }

  if (method === 'GET' && path === '/recommendations/fyp') {
    const authUser = await authenticate(request, env);
    const rawUserId = qs.get('user_id');
    const userId = authUser ? Number(authUser.id) : /^\d+$/.test(String(rawUserId || '')) ? Number(rawUserId) : null;
    let sessionId = qs.get('session_id') || request.headers.get('X-Device-Id') || null;
    if (!sessionId && rawUserId != null && !/^\d+$/.test(String(rawUserId))) {
      sessionId = String(rawUserId);
    }
    const page = Math.max(1, parseInt(qs.get('page') || '1', 10));
    const limit = Math.max(1, Math.min(50, parseInt(qs.get('limit') || '20', 10)));
    const result = await computeFypRecommendations(env, userId, sessionId, page, limit);
    return json({
      success: true,
      status: 'success',
      dominant_intent: result.dominant_intent,
      meta: result.meta,
      data: result.data,
    });
  }

  // 2. Public Catalog
  if (method === 'GET' && path === '/catalog/home') {
    const [featProd, newProd, popProd, cats, featRentals, featPkgs] = await Promise.all([
      env.DB.prepare('SELECT * FROM products WHERE is_active = 1 AND is_featured = 1 ORDER BY id ASC LIMIT 8').all(),
      env.DB.prepare('SELECT * FROM products WHERE is_active = 1 ORDER BY id DESC LIMIT 8').all(),
      env.DB.prepare('SELECT * FROM products WHERE is_active = 1 ORDER BY sales_count DESC, id ASC LIMIT 8').all(),
      env.DB.prepare(
        `SELECT c.*, (SELECT COUNT(*) FROM products p WHERE p.category_id = c.id AND p.is_active = 1) AS products_count
         FROM categories c WHERE c.is_active = 1 ORDER BY c.id ASC`
      ).all(),
      env.DB.prepare('SELECT * FROM rental_items WHERE is_active = 1 AND is_featured = 1 ORDER BY id ASC LIMIT 6').all(),
      env.DB.prepare('SELECT * FROM packages WHERE is_active = 1 AND is_featured = 1 ORDER BY id ASC LIMIT 6').all(),
    ]);

    return ok({
      featured_products: await hydrateProducts(env, featProd.results || []),
      new_arrivals: await hydrateProducts(env, newProd.results || []),
      popular_products: await hydrateProducts(env, popProd.results || []),
      categories: (cats.results || []).map(formatCategory),
      featured_rentals: await hydrateRentals(env, featRentals.results || []),
      featured_packages: await hydratePackages(env, featPkgs.results || []),
      stats: { collectors: 10000, rating: 4.9 },
    });
  }

  if (method === 'GET' && path === '/catalog/categories') {
    const cats = await env.DB.prepare(
      `SELECT c.*, (SELECT COUNT(*) FROM products p WHERE p.category_id = c.id AND p.is_active = 1) AS products_count
       FROM categories c WHERE c.is_active = 1 ORDER BY c.id ASC`
    ).all();
    return ok((cats.results || []).map(formatCategory));
  }

  if (method === 'GET' && path === '/catalog/products/featured') {
    const rows = await env.DB.prepare(
      'SELECT * FROM products WHERE is_active = 1 AND is_featured = 1 ORDER BY id ASC LIMIT 8'
    ).all();
    return ok(await hydrateProducts(env, rows.results || []));
  }

  if (method === 'GET' && path === '/catalog/products') {
    const page = Math.max(1, parseInt(qs.get('page') || '1', 10));
    const perPage = Math.max(1, Math.min(50, parseInt(qs.get('per_page') || '12', 10)));
    const search = (qs.get('search') || '').trim();
    const category = (qs.get('category') || '').trim();
    const scale = (qs.get('scale') || '').trim();
    const productType = (qs.get('product_type') || '').trim();
    const inStock = qs.get('in_stock') === '1' || qs.get('in_stock') === 'true';
    const minPrice = qs.get('min_price') ? parseFloat(qs.get('min_price')) : null;
    const maxPrice = qs.get('max_price') ? parseFloat(qs.get('max_price')) : null;
    const sort = qs.get('sort') || 'newest';

    const where = ['p.is_active = 1'];
    const params = [];
    if (search) {
      where.push('(p.name LIKE ? OR p.series LIKE ? OR p.sku LIKE ?)');
      params.push(`%${search}%`, `%${search}%`, `%${search}%`);
    }
    if (category) {
      where.push('c.slug = ?');
      params.push(category);
    }
    if (scale) {
      where.push('p.scale = ?');
      params.push(scale);
    }
    if (productType) {
      where.push('p.product_type = ?');
      params.push(productType);
    }
    if (inStock) where.push('p.stock > 0');
    if (minPrice !== null && !Number.isNaN(minPrice)) {
      where.push('p.price >= ?');
      params.push(minPrice);
    }
    if (maxPrice !== null && !Number.isNaN(maxPrice)) {
      where.push('p.price <= ?');
      params.push(maxPrice);
    }

    const orderMap = {
      price_asc: 'p.price ASC, p.id DESC',
      price_desc: 'p.price DESC, p.id DESC',
      popular: 'p.sales_count DESC, p.id DESC',
      newest: 'p.id DESC',
    };
    const orderBy = orderMap[sort] || orderMap.newest;
    const whereClause = where.join(' AND ');

    const countRow = await env.DB.prepare(
      `SELECT COUNT(*) AS cnt FROM products p LEFT JOIN categories c ON c.id = p.category_id WHERE ${whereClause}`
    )
      .bind(...params)
      .first();
    const total = Number(countRow?.cnt ?? 0);

    const rows = await env.DB.prepare(
      `SELECT p.* FROM products p LEFT JOIN categories c ON c.id = p.category_id WHERE ${whereClause} ORDER BY ${orderBy} LIMIT ? OFFSET ?`
    )
      .bind(...params, perPage, (page - 1) * perPage)
      .all();

    return ok(await hydrateProducts(env, rows.results || []), null, 200, {
      meta: paginateMeta(total, page, perPage),
    });
  }

  let match;
  if (method === 'GET' && (match = path.match(/^\/catalog\/products\/([^/]+)\/reviews$/))) {
    const prod = await env.DB.prepare('SELECT id FROM products WHERE slug = ? AND is_active = 1').bind(decodeURIComponent(match[1])).first();
    if (!prod) return err('Product not found.', 404);
    const rows = (
      await env.DB.prepare(
        'SELECT id, reviewer_name, rating, comment, is_verified_purchase, created_at FROM product_reviews WHERE product_id = ? ORDER BY id DESC LIMIT 50'
      )
        .bind(prod.id)
        .all()
    ).results || [];
    const count = rows.length;
    const avg = count > 0 ? Math.round((rows.reduce((s, r) => s + Number(r.rating), 0) / count) * 10) / 10 : 0;
    return ok({
      average_rating: avg,
      total_reviews: count,
      reviews: rows.map((r) => ({
        id: Number(r.id),
        reviewer_name: r.reviewer_name,
        rating: Number(r.rating),
        comment: r.comment ?? null,
        is_verified_purchase: Boolean(r.is_verified_purchase),
        created_at: r.created_at,
      })),
    });
  }

  if (method === 'GET' && (match = path.match(/^\/catalog\/products\/([^/]+)$/))) {
    const slug = decodeURIComponent(match[1]);
    const prod = await env.DB.prepare('SELECT * FROM products WHERE slug = ? AND is_active = 1').bind(slug).first();
    if (!prod) return err('Product not found.', 404);
    const [hydrated] = await hydrateProducts(env, [prod]);
    return ok(hydrated);
  }

  // 3. Public Packages
  if (method === 'GET' && path === '/packages') {
    const search = (qs.get('search') || '').trim();
    const packageType = (qs.get('package_type') || '').trim();
    const availability = (qs.get('availability_status') || '').trim();
    const sort = qs.get('sort') || 'newest';
    const where = ['is_active = 1'];
    const params = [];
    if (search) {
      where.push('(name LIKE ? OR description LIKE ?)');
      params.push(`%${search}%`, `%${search}%`);
    }
    if (packageType) {
      where.push('package_type = ?');
      params.push(packageType);
    }
    if (availability) {
      where.push('availability_status = ?');
      params.push(availability);
    }
    const orderMap = {
      price_asc: 'price ASC, id DESC',
      price_desc: 'price DESC, id DESC',
      newest: 'id DESC',
    };
    const orderBy = orderMap[sort] || orderMap.newest;
    const rows = await env.DB.prepare(
      `SELECT * FROM packages WHERE ${where.join(' AND ')} ORDER BY ${orderBy} LIMIT 50`
    )
      .bind(...params)
      .all();
    return ok(await hydratePackages(env, rows.results || []));
  }

  if (method === 'GET' && (match = path.match(/^\/packages\/([^/]+)$/))) {
    const slug = decodeURIComponent(match[1]);
    const pkg = await env.DB.prepare('SELECT * FROM packages WHERE slug = ? AND is_active = 1').bind(slug).first();
    if (!pkg) return err('Package not found.', 404);
    const [hydrated] = await hydratePackages(env, [pkg]);
    return ok(hydrated);
  }

  // 4. Public Rentals
  if (method === 'GET' && path === '/rentals') {
    const search = (qs.get('search') || '').trim();
    const sort = qs.get('sort') || 'newest';
    const where = ['is_active = 1'];
    const params = [];
    if (search) {
      where.push('(name LIKE ? OR series LIKE ? OR description LIKE ?)');
      params.push(`%${search}%`, `%${search}%`, `%${search}%`);
    }
    const orderMap = {
      price_asc: 'daily_rate ASC, id DESC',
      price_desc: 'daily_rate DESC, id DESC',
      newest: 'id DESC',
    };
    const orderBy = orderMap[sort] || orderMap.newest;
    const rows = await env.DB.prepare(
      `SELECT * FROM rental_items WHERE ${where.join(' AND ')} ORDER BY ${orderBy} LIMIT 50`
    )
      .bind(...params)
      .all();
    return ok(await hydrateRentals(env, rows.results || []));
  }

  if (method === 'GET' && (match = path.match(/^\/rentals\/([^/]+)\/availability$/))) {
    const slug = decodeURIComponent(match[1]);
    const startDate = qs.get('start_date');
    const endDate = qs.get('end_date');
    const quantity = Math.max(1, parseInt(qs.get('quantity') || '1', 10));
    const days = startDate && endDate ? calcDaysInclusive(startDate, endDate) : null;
    if (!days) return err('Invalid start_date or end_date.', 422);

    const item = await env.DB.prepare('SELECT * FROM rental_items WHERE slug = ? AND is_active = 1').bind(slug).first();
    if (!item) return err('Rental item not found.', 404);

    const reserved = await getBookedUnits(env, Number(item.id), startDate, endDate);
    const avail = Math.max(0, Number(item.total_units) - reserved);
    const dailyRate = Number(item.daily_rate);
    const depositTotal = Math.round(Number(item.deposit_amount ?? 0) * quantity * 100) / 100;
    const rentalSubtotal = Math.round(dailyRate * days * quantity * 100) / 100;
    const totalCost = Math.round((rentalSubtotal + depositTotal) * 100) / 100;

    return ok({
      available_units: avail,
      requested_quantity: quantity,
      is_available: avail >= quantity,
      pricing: {
        duration_days: days,
        daily_rate: dailyRate,
        rental_subtotal: rentalSubtotal,
        deposit_total: depositTotal,
        total_cost: totalCost,
      },
    });
  }

  if (method === 'GET' && (match = path.match(/^\/rentals\/([^/]+)$/))) {
    const slug = decodeURIComponent(match[1]);
    const item = await env.DB.prepare('SELECT * FROM rental_items WHERE slug = ? AND is_active = 1').bind(slug).first();
    if (!item) return err('Rental item not found.', 404);
    const [hydrated] = await hydrateRentals(env, [item]);
    return ok(hydrated);
  }

  // 5. Auth (Public)
  if (method === 'POST' && path === '/auth/register') {
    const body = await readBody(request);
    const name = String(body.name || '').trim();
    const email = String(body.email || '').trim().toLowerCase();
    const phone = body.phone ? String(body.phone).trim() : null;
    const password = String(body.password || '');
    const passwordConfirmation = String(body.password_confirmation || '');

    if (!name || !email || !email.includes('@')) return err('Valid name and email are required.', 422);
    if (password.length < 8) return err('Password must be at least 8 characters.', 422);
    if (password !== passwordConfirmation) return err('Password confirmation does not match.', 422);

    const existing = await env.DB.prepare('SELECT id FROM users WHERE email = ?').bind(email).first();
    if (existing) return err('The email has already been taken.', 422, { email: ['The email has already been taken.'] });

    const customerRole = await env.DB.prepare("SELECT * FROM roles WHERE name = 'customer'").first();
    const hash = await hashPassword(password);
    const ts = nowIso();
    const ins = await env.DB.prepare(
      'INSERT INTO users (role_id, name, email, phone, password_hash, is_active, created_at, updated_at) VALUES (?, ?, ?, ?, ?, 1, ?, ?)'
    )
      .bind(customerRole.id, name, email, phone, hash, ts, ts)
      .run();

    const user = await env.DB.prepare(
      'SELECT u.*, r.name AS role_name, r.display_name AS role_display_name FROM users u JOIN roles r ON r.id = u.role_id WHERE u.id = ?'
    )
      .bind(ins.meta.last_row_id)
      .first();
    const token = await issueToken(env, user.id, body.device_name || 'scaleverse-flutter');
    const guestSid = body.session_id || body.device_id || request.headers.get('X-Device-Id');
    if (guestSid) await mergeGuestInteractions(env, guestSid, user.id);
    return ok({ user: formatUser(user), token }, 'Registration successful.', 201);
  }

  if (method === 'POST' && (path === '/auth/login' || path === '/auth/admin/login')) {
    const body = await readBody(request);
    const email = String(body.email || '').trim().toLowerCase();
    const password = String(body.password || '');
    const user = await env.DB.prepare(
      'SELECT u.*, r.name AS role_name, r.display_name AS role_display_name FROM users u JOIN roles r ON r.id = u.role_id WHERE LOWER(u.email) = ?'
    )
      .bind(email)
      .first();

    if (!user || !(await verifyPassword(password, user.password_hash))) {
      return err('Invalid credentials.', 401);
    }
    if (Number(user.is_active) !== 1) return err('Account is deactivated.', 403);
    if (path === '/auth/admin/login' && !isAdminUser(user)) {
      return err('Access denied. Admin account required.', 403);
    }
    const token = await issueToken(env, user.id, body.device_name || 'scaleverse-flutter');
    const guestSid = body.session_id || body.device_id || request.headers.get('X-Device-Id');
    if (guestSid) await mergeGuestInteractions(env, guestSid, user.id);
    if (isAdminUser(user)) {
      await logActivity(env, user.id, 'admin_login', 'User', user.id, `${user.name} signed in.`, null, null, request);
    }
    return ok({ user: formatUser(user), token }, 'Login successful.');
  }

  if (method === 'POST' && path === '/auth/forgot-password') {
    const body = await readBody(request);
    const email = String(body.email || '').trim().toLowerCase();
    if (!email) return err('Email is required.', 422);
    return ok(null, 'If the email exists, password reset instructions have been sent.');
  }

  // 6. Authenticated Routes
  const user = await authenticate(request, env);
  if (!user) return err('Unauthenticated.', 401);

  if (method === 'GET' && path === '/auth/me') return ok(formatUser(user));
  if (method === 'POST' && path === '/auth/logout') {
    await env.DB.prepare('DELETE FROM personal_access_tokens WHERE id = ?').bind(user.token_id).run();
    return ok(null, 'Logged out.');
  }
  if (method === 'POST' && path === '/auth/logout-all') {
    await env.DB.prepare('DELETE FROM personal_access_tokens WHERE user_id = ?').bind(user.id).run();
    return ok(null, 'Logged out from all sessions.');
  }

  // Cart
  if (method === 'GET' && path === '/cart') {
    return ok(await buildCartPayload(env, user.id));
  }
  if (method === 'POST' && path === '/cart/items') {
    const body = await readBody(request);
    const productId = parseInt(body.product_id, 10);
    const quantity = Math.max(1, parseInt(body.quantity || '1', 10));
    const prod = await env.DB.prepare('SELECT * FROM products WHERE id = ? AND is_active = 1').bind(productId).first();
    if (!prod) return err('Product not found.', 404);
    const cart = await getOrCreateActiveCart(env, user.id);
    const existing = await env.DB.prepare('SELECT * FROM cart_items WHERE cart_id = ? AND product_id = ?')
      .bind(cart.id, productId)
      .first();
    const newQty = (existing ? Number(existing.quantity) : 0) + quantity;
    if (newQty > Number(prod.stock)) {
      return err(`Only ${prod.stock} unit(s) available in stock.`, 422);
    }
    const ts = nowIso();
    if (existing) {
      await env.DB.prepare('UPDATE cart_items SET quantity = ?, unit_price = ?, updated_at = ? WHERE id = ?')
        .bind(newQty, Number(prod.price), ts, existing.id)
        .run();
    } else {
      await env.DB.prepare(
        'INSERT INTO cart_items (cart_id, product_id, quantity, unit_price, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)'
      )
        .bind(cart.id, productId, newQty, Number(prod.price), ts, ts)
        .run();
    }
    await env.DB.prepare('UPDATE carts SET updated_at = ? WHERE id = ?').bind(ts, cart.id).run();
    await trackInteraction(env, {
      event_type: 'cart',
      product_id: productId,
      category_id: prod.category_id,
      session_id: body.session_id || request.headers.get('X-Device-Id'),
    }, user);
    return ok(await buildCartPayload(env, user.id), 'Added to cart.', 201);
  }
  if (method === 'PATCH' && (match = path.match(/^\/cart\/items\/(\d+)$/))) {
    const itemId = parseInt(match[1], 10);
    const body = await readBody(request);
    const quantity = parseInt(body.quantity, 10);
    const cart = await getOrCreateActiveCart(env, user.id);
    const item = await env.DB.prepare('SELECT * FROM cart_items WHERE id = ? AND cart_id = ?')
      .bind(itemId, cart.id)
      .first();
    if (!item) return err('Cart item not found.', 404);
    if (quantity <= 0) {
      await env.DB.prepare('DELETE FROM cart_items WHERE id = ?').bind(itemId).run();
    } else {
      const prod = await env.DB.prepare('SELECT stock FROM products WHERE id = ?').bind(item.product_id).first();
      if (!prod || quantity > Number(prod.stock)) {
        return err(`Only ${prod?.stock ?? 0} unit(s) available in stock.`, 422);
      }
      await env.DB.prepare('UPDATE cart_items SET quantity = ?, updated_at = ? WHERE id = ?')
        .bind(quantity, nowIso(), itemId)
        .run();
    }
    return ok(await buildCartPayload(env, user.id));
  }
  if (method === 'DELETE' && (match = path.match(/^\/cart\/items\/(\d+)$/))) {
    const itemId = parseInt(match[1], 10);
    const cart = await getOrCreateActiveCart(env, user.id);
    await env.DB.prepare('DELETE FROM cart_items WHERE id = ? AND cart_id = ?').bind(itemId, cart.id).run();
    return ok(await buildCartPayload(env, user.id));
  }
  if (method === 'POST' && path === '/cart/packages') {
    const body = await readBody(request);
    const packageId = parseInt(body.package_id, 10);
    const quantity = Math.max(1, parseInt(body.quantity || '1', 10));
    const pkg = await env.DB.prepare('SELECT * FROM packages WHERE id = ? AND is_active = 1').bind(packageId).first();
    if (!pkg) return err('Package not found.', 404);
    const cart = await getOrCreateActiveCart(env, user.id);
    const existing = await env.DB.prepare('SELECT * FROM cart_package_items WHERE cart_id = ? AND package_id = ?')
      .bind(cart.id, packageId)
      .first();
    const newQty = (existing ? Number(existing.quantity) : 0) + quantity;
    if (newQty > Number(pkg.stock)) {
      return err(`Only ${pkg.stock} package(s) available in stock.`, 422);
    }
    const ts = nowIso();
    if (existing) {
      await env.DB.prepare('UPDATE cart_package_items SET quantity = ?, unit_price = ?, updated_at = ? WHERE id = ?')
        .bind(newQty, Number(pkg.price), ts, existing.id)
        .run();
    } else {
      await env.DB.prepare(
        'INSERT INTO cart_package_items (cart_id, package_id, quantity, unit_price, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)'
      )
        .bind(cart.id, packageId, newQty, Number(pkg.price), ts, ts)
        .run();
    }
    await env.DB.prepare('UPDATE carts SET updated_at = ? WHERE id = ?').bind(ts, cart.id).run();
    return ok(await buildCartPayload(env, user.id), 'Package added to cart.', 201);
  }
  if (method === 'PATCH' && (match = path.match(/^\/cart\/packages\/(\d+)$/))) {
    const itemId = parseInt(match[1], 10);
    const body = await readBody(request);
    const quantity = parseInt(body.quantity, 10);
    const cart = await getOrCreateActiveCart(env, user.id);
    const item = await env.DB.prepare('SELECT * FROM cart_package_items WHERE id = ? AND cart_id = ?')
      .bind(itemId, cart.id)
      .first();
    if (!item) return err('Cart package item not found.', 404);
    if (quantity <= 0) {
      await env.DB.prepare('DELETE FROM cart_package_items WHERE id = ?').bind(itemId).run();
    } else {
      const pkg = await env.DB.prepare('SELECT stock FROM packages WHERE id = ?').bind(item.package_id).first();
      if (!pkg || quantity > Number(pkg.stock)) {
        return err(`Only ${pkg?.stock ?? 0} package(s) available in stock.`, 422);
      }
      await env.DB.prepare('UPDATE cart_package_items SET quantity = ?, updated_at = ? WHERE id = ?')
        .bind(quantity, nowIso(), itemId)
        .run();
    }
    return ok(await buildCartPayload(env, user.id));
  }
  if (method === 'DELETE' && (match = path.match(/^\/cart\/packages\/(\d+)$/))) {
    const itemId = parseInt(match[1], 10);
    const cart = await getOrCreateActiveCart(env, user.id);
    await env.DB.prepare('DELETE FROM cart_package_items WHERE id = ? AND cart_id = ?').bind(itemId, cart.id).run();
    return ok(await buildCartPayload(env, user.id));
  }

  // Checkout & Customer Orders
  if (method === 'POST' && path === '/checkout') {
    const body = await readBody(request);
    const required = [
      'customer_name',
      'customer_email',
      'customer_phone',
      'shipping_address',
      'shipping_city',
      'shipping_province',
      'shipping_postal_code',
      'payment_method',
    ];
    for (const f of required) {
      if (!String(body[f] || '').trim()) return err(`Field ${f} is required.`, 422);
    }

    const cart = await getOrCreateActiveCart(env, user.id);
    const prodItems = (await env.DB.prepare('SELECT * FROM cart_items WHERE cart_id = ?').bind(cart.id).all()).results || [];
    const pkgItems = (await env.DB.prepare('SELECT * FROM cart_package_items WHERE cart_id = ?').bind(cart.id).all()).results || [];
    if (!prodItems.length && !pkgItems.length) return err('Your shopping cart is empty.', 422);

    let subtotal = 0;
    const pendingLines = [];
    const stockStatements = [];

    for (const ci of prodItems) {
      const prod = await env.DB.prepare('SELECT * FROM products WHERE id = ? AND is_active = 1').bind(ci.product_id).first();
      if (!prod) return err('One of the products in your cart is unavailable.', 422);
      if (Number(prod.stock) < Number(ci.quantity)) {
        return err(`Insufficient stock for ${prod.name} (${prod.stock} remaining).`, 422);
      }
      const unitPrice = Number(prod.price);
      const lineSubtotal = Math.round(unitPrice * Number(ci.quantity) * 100) / 100;
      subtotal += lineSubtotal;
      stockStatements.push(
        env.DB.prepare('UPDATE products SET stock = stock - ?, sales_count = sales_count + ? WHERE id = ?')
          .bind(Number(ci.quantity), Number(ci.quantity), prod.id)
      );
      pendingLines.push({
        item_type: 'product',
        product_id: prod.id,
        package_id: null,
        product_name: prod.name,
        product_sku: prod.sku,
        quantity: Number(ci.quantity),
        unit_price: unitPrice,
        subtotal: lineSubtotal,
      });
    }

    for (const cpi of pkgItems) {
      const pkg = await env.DB.prepare('SELECT * FROM packages WHERE id = ? AND is_active = 1').bind(cpi.package_id).first();
      if (!pkg) return err('One of the packages in your cart is unavailable.', 422);
      if (Number(pkg.stock) < Number(cpi.quantity)) {
        return err(`Insufficient stock for package ${pkg.name} (${pkg.stock} remaining).`, 422);
      }
      const unitPrice = Number(pkg.price);
      const lineSubtotal = Math.round(unitPrice * Number(cpi.quantity) * 100) / 100;
      subtotal += lineSubtotal;
      stockStatements.push(
        env.DB.prepare('UPDATE packages SET stock = stock - ? WHERE id = ?').bind(Number(cpi.quantity), pkg.id)
      );
      pendingLines.push({
        item_type: 'package',
        product_id: null,
        package_id: pkg.id,
        product_name: pkg.name,
        product_sku: pkg.sku,
        quantity: Number(cpi.quantity),
        unit_price: unitPrice,
        subtotal: lineSubtotal,
      });
    }

    subtotal = Math.round(subtotal * 100) / 100;
    const resolvedShipping = resolveShippingRate(body.shipping_province, body.shipping_courier, body.shipping_service);
    const shippingCourier = resolvedShipping ? resolvedShipping.courier : body.shipping_courier ? String(body.shipping_courier).trim() : null;
    const shippingService = resolvedShipping ? resolvedShipping.service : body.shipping_service ? String(body.shipping_service).trim() : null;
    const shippingCost = resolvedShipping ? Number(resolvedShipping.cost) : 0;

    let appliedCoupon = null;
    let discountAmount = 0;
    if (body.coupon_code && String(body.coupon_code).trim()) {
      const code = String(body.coupon_code).trim().toUpperCase();
      const coupon = await env.DB.prepare('SELECT * FROM coupons WHERE UPPER(code) = ? AND is_active = 1').bind(code).first();
      if (!coupon) return err('Kode voucher tidak ditemukan atau sudah tidak aktif.', 422);
      if (coupon.expires_at && Date.parse(coupon.expires_at) <= Date.now()) {
        return err('Kode voucher ini sudah kedaluwarsa.', 422);
      }
      if (coupon.usage_limit != null && Number(coupon.used_count ?? 0) >= Number(coupon.usage_limit)) {
        return err('Kuota penggunaan voucher sudah habis.', 422);
      }
      if (subtotal < Number(coupon.min_order_amount ?? 0)) {
        return err(`Minimum belanja untuk voucher ini adalah Rp ${Number(coupon.min_order_amount)}.`, 422);
      }
      appliedCoupon = coupon;
      discountAmount = computeCouponDiscount(coupon, subtotal);
    }

    const totalAmount = Math.max(0, Math.round((subtotal - discountAmount + shippingCost) * 100) / 100);
    const ts = nowIso();
    const orderNumber = `SVS-${todayString().replace(/-/g, '')}-${randomCode(6)}`;
    const ins = await env.DB.prepare(
      `INSERT INTO orders (
        order_number, user_id, customer_name, customer_email, customer_phone,
        shipping_address, shipping_city, shipping_province, shipping_postal_code,
        shipping_courier, shipping_service, coupon_code, discount_amount,
        payment_method, subtotal, shipping_cost, total_amount,
        payment_status, status, notes, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', 'pending', ?, ?, ?)`
    )
      .bind(
        orderNumber,
        user.id,
        String(body.customer_name).trim(),
        String(body.customer_email).trim(),
        String(body.customer_phone).trim(),
        String(body.shipping_address).trim(),
        String(body.shipping_city).trim(),
        String(body.shipping_province).trim(),
        String(body.shipping_postal_code).trim(),
        shippingCourier,
        shippingService,
        appliedCoupon ? appliedCoupon.code : null,
        discountAmount,
        String(body.payment_method).trim(),
        subtotal,
        shippingCost,
        totalAmount,
        body.notes ? String(body.notes).trim() : null,
        ts,
        ts
      )
      .run();

    const orderId = ins.meta.last_row_id;
    const itemStmts = pendingLines.map((line) =>
      env.DB.prepare(
        'INSERT INTO order_items (order_id, item_type, product_id, package_id, product_name, product_sku, quantity, unit_price, subtotal, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
      ).bind(
        orderId,
        line.item_type,
        line.product_id,
        line.package_id,
        line.product_name,
        line.product_sku,
        line.quantity,
        line.unit_price,
        line.subtotal,
        ts
      )
    );
    const postBatch = [
      ...stockStatements,
      ...itemStmts,
      env.DB.prepare("UPDATE carts SET status = 'checked_out', checked_out_at = ?, updated_at = ? WHERE id = ?")
        .bind(ts, ts, cart.id),
    ];
    if (appliedCoupon) {
      postBatch.push(
        env.DB.prepare('UPDATE coupons SET used_count = used_count + 1, updated_at = ? WHERE id = ?').bind(ts, appliedCoupon.id)
      );
    }
    await env.DB.batch(postBatch);

    for (const line of pendingLines) {
      if (line.item_type === 'product' && line.product_id) {
        await trackInteraction(env, { event_type: 'purchase', product_id: line.product_id }, user);
      }
    }

    await notifyAdmins(
      env,
      'order_new',
      'Pesanan Baru Masuk',
      `Order ${orderNumber} dari ${String(body.customer_name).trim()} senilai Rp ${Math.round(totalAmount)}.`,
      'order',
      orderId
    );

    const orderRow = await env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(orderId).first();
    const [hydrated] = await hydrateOrders(env, [orderRow]);
    return ok(hydrated, 'Order placed successfully.', 201);
  }

  if (method === 'GET' && path === '/orders') {
    const page = Math.max(1, parseInt(qs.get('page') || '1', 10));
    const perPage = Math.max(1, Math.min(50, parseInt(qs.get('per_page') || '15', 10)));
    const countRow = await env.DB.prepare('SELECT COUNT(*) AS cnt FROM orders WHERE user_id = ?').bind(user.id).first();
    const rows = await env.DB.prepare('SELECT * FROM orders WHERE user_id = ? ORDER BY id DESC LIMIT ? OFFSET ?')
      .bind(user.id, perPage, (page - 1) * perPage)
      .all();
    return ok(await hydrateOrders(env, rows.results || []), null, 200, {
      meta: paginateMeta(Number(countRow?.cnt ?? 0), page, perPage),
    });
  }

  if (method === 'GET' && (match = path.match(/^\/orders\/(\d+)$/))) {
    const order = await env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(parseInt(match[1], 10)).first();
    if (!order) return err('Order not found.', 404);
    if (Number(order.user_id) !== Number(user.id)) return err('Forbidden.', 403);
    const [hydrated] = await hydrateOrders(env, [order]);
    return ok(hydrated);
  }

  if (method === 'POST' && (match = path.match(/^\/orders\/(\d+)\/confirm-payment$/))) {
    const order = await env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(parseInt(match[1], 10)).first();
    if (!order) return err('Order not found.', 404);
    if (Number(order.user_id) !== Number(user.id)) return err('Forbidden.', 403);
    if (order.status === 'cancelled') return err('Cancelled orders cannot be confirmed for payment.', 422);
    if (order.payment_status === 'paid') return err('This order has already been verified as paid.', 422);
    const body = await readBody(request);
    if (body.payment_proof_image && !sanitizeProofImage(body.payment_proof_image)) {
      return err('Format atau ukuran bukti transfer tidak valid (maks ~480KB data URL gambar).', 422);
    }
    const proofImage = sanitizeProofImage(body.payment_proof_image);
    const ts = nowIso();
    await env.DB.prepare(
      "UPDATE orders SET payment_status = 'awaiting_verification', payment_reference = COALESCE(?, payment_reference), payment_proof_image = COALESCE(?, payment_proof_image), payment_confirmed_at = ?, updated_at = ? WHERE id = ?"
    )
      .bind(body.payment_reference ? String(body.payment_reference).trim() : null, proofImage, ts, ts, order.id)
      .run();
    await notifyAdmins(
      env,
      'payment_submitted',
      'Bukti Pembayaran QRIS Order',
      `${user.name} mengirim konfirmasi pembayaran untuk ${order.order_number}.`,
      'order',
      order.id
    );
    const updated = await env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(order.id).first();
    const [hydrated] = await hydrateOrders(env, [updated]);
    return ok(hydrated, 'Payment confirmation submitted. Admin will verify shortly.');
  }

  // Customer Rentals
  if (method === 'GET' && path === '/rental-bookings') {
    const rows = await env.DB.prepare('SELECT * FROM rental_bookings WHERE user_id = ? ORDER BY id DESC LIMIT 50')
      .bind(user.id)
      .all();
    return ok(await hydrateRentalBookings(env, rows.results || []));
  }

  if (method === 'POST' && path === '/rental-bookings') {
    const body = await readBody(request);
    const rentalItemId = parseInt(body.rental_item_id, 10);
    const quantity = Math.max(1, parseInt(body.quantity || '1', 10));
    const startDate = String(body.start_date || '').trim();
    const endDate = String(body.end_date || '').trim();
    const days = calcDaysInclusive(startDate, endDate);
    if (!days) return err('Invalid rental dates.', 422);
    if (!String(body.customer_name || '').trim() || !String(body.customer_phone || '').trim() || !String(body.shipping_address || '').trim()) {
      return err('Customer name, phone, and shipping address are required.', 422);
    }

    const item = await env.DB.prepare('SELECT * FROM rental_items WHERE id = ? AND is_active = 1').bind(rentalItemId).first();
    if (!item) return err('Rental item not found.', 404);
    const reserved = await getBookedUnits(env, rentalItemId, startDate, endDate);
    const avail = Math.max(0, Number(item.total_units) - reserved);
    if (avail < quantity) {
      return err(`Only ${avail} unit(s) available for those dates.`, 422);
    }

    const dailyRate = Number(item.daily_rate);
    const depositTotal = Math.round(Number(item.deposit_amount ?? 0) * quantity * 100) / 100;
    const totalCost = Math.round((dailyRate * days * quantity + depositTotal) * 100) / 100;
    const ts = nowIso();
    const bookingNumber = `RNT-${todayString().replace(/-/g, '')}-${randomCode(6)}`;

    const ins = await env.DB.prepare(
      `INSERT INTO rental_bookings (
        booking_number, user_id, rental_item_id, quantity, start_date, end_date,
        duration_days, daily_rate, deposit_amount, total_cost,
        payment_method, payment_status, status, customer_name, customer_phone,
        shipping_address, notes, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'qris', 'pending', 'pending', ?, ?, ?, ?, ?, ?)`
    )
      .bind(
        bookingNumber,
        user.id,
        rentalItemId,
        quantity,
        startDate,
        endDate,
        days,
        dailyRate,
        depositTotal,
        totalCost,
        String(body.customer_name).trim(),
        String(body.customer_phone).trim(),
        String(body.shipping_address).trim(),
        body.notes ? String(body.notes).trim() : null,
        ts,
        ts
      )
      .run();

    const booking = await env.DB.prepare('SELECT * FROM rental_bookings WHERE id = ?').bind(ins.meta.last_row_id).first();
    const [hydrated] = await hydrateRentalBookings(env, [booking]);
    return ok(hydrated, 'Rental booking submitted.', 201);
  }

  if (method === 'PATCH' && (match = path.match(/^\/rental-bookings\/(\d+)\/cancel$/))) {
    const b = await env.DB.prepare('SELECT * FROM rental_bookings WHERE id = ?').bind(parseInt(match[1], 10)).first();
    if (!b) return err('Booking not found.', 404);
    if (Number(b.user_id) !== Number(user.id)) return err('Forbidden.', 403);
    if (b.status === 'active' || b.status === 'returned') {
      return err('Active or returned rentals cannot be cancelled.', 422);
    }
    await env.DB.prepare("UPDATE rental_bookings SET status = 'cancelled', updated_at = ? WHERE id = ?")
      .bind(nowIso(), b.id)
      .run();
    const updated = await env.DB.prepare('SELECT * FROM rental_bookings WHERE id = ?').bind(b.id).first();
    const [hydrated] = await hydrateRentalBookings(env, [updated]);
    return ok(hydrated, 'Rental booking cancelled.');
  }

  if (method === 'POST' && (match = path.match(/^\/rental-bookings\/(\d+)\/confirm-payment$/))) {
    const b = await env.DB.prepare('SELECT * FROM rental_bookings WHERE id = ?').bind(parseInt(match[1], 10)).first();
    if (!b) return err('Booking not found.', 404);
    if (Number(b.user_id) !== Number(user.id)) return err('Forbidden.', 403);
    if (b.status === 'cancelled') return err('Cancelled bookings cannot be confirmed.', 422);
    if (b.payment_status === 'paid') return err('Already verified as paid.', 422);
    const body = await readBody(request);
    if (body.payment_proof_image && !sanitizeProofImage(body.payment_proof_image)) {
      return err('Format atau ukuran bukti transfer tidak valid (maks ~480KB data URL gambar).', 422);
    }
    const proofImage = sanitizeProofImage(body.payment_proof_image);
    const ts = nowIso();
    await env.DB.prepare(
      "UPDATE rental_bookings SET payment_status = 'awaiting_verification', payment_reference = COALESCE(?, payment_reference), payment_proof_image = COALESCE(?, payment_proof_image), payment_confirmed_at = ?, updated_at = ? WHERE id = ?"
    )
      .bind(body.payment_reference ? String(body.payment_reference).trim() : null, proofImage, ts, ts, b.id)
      .run();
    await notifyAdmins(
      env,
      'rental_payment_submitted',
      'Bukti Pembayaran QRIS Rental',
      `${user.name} mengirim konfirmasi pembayaran sewa untuk ${b.booking_number}.`,
      'rental_booking',
      b.id
    );
    const updated = await env.DB.prepare('SELECT * FROM rental_bookings WHERE id = ?').bind(b.id).first();
    const [hydrated] = await hydrateRentalBookings(env, [updated]);
    return ok(hydrated, 'Rental payment confirmation submitted.');
  }

  // Wishlist
  if (method === 'GET' && path === '/wishlist') {
    const rows = await env.DB.prepare('SELECT product_id FROM wishlists WHERE user_id = ?').bind(user.id).all();
    const productIds = (rows.results || []).map((r) => Number(r.product_id));
    const products = productIds.length
      ? await hydrateProducts(
          env,
          (await env.DB.prepare(`SELECT * FROM products WHERE id IN (${productIds.map(() => '?').join(',')})`).bind(...productIds).all()).results || []
        )
      : [];
    return ok({ product_ids: productIds, products });
  }
  if (method === 'POST' && path === '/wishlist/toggle') {
    const body = await readBody(request);
    const productId = parseInt(body.product_id, 10);
    if (!productId) return err('product_id is required.', 422);
    const exists = await env.DB.prepare('SELECT id FROM wishlists WHERE user_id = ? AND product_id = ?')
      .bind(user.id, productId)
      .first();
    let wishlisted = false;
    if (exists) {
      await env.DB.prepare('DELETE FROM wishlists WHERE id = ?').bind(exists.id).run();
    } else {
      await env.DB.prepare('INSERT INTO wishlists (user_id, product_id, created_at) VALUES (?, ?, ?)')
        .bind(user.id, productId, nowIso())
        .run();
      wishlisted = true;
    }
    const rows = await env.DB.prepare('SELECT product_id FROM wishlists WHERE user_id = ?').bind(user.id).all();
    return ok({ wishlisted, product_ids: (rows.results || []).map((r) => Number(r.product_id)) });
  }

  // Coupons validation
  if (method === 'POST' && path === '/coupons/validate') {
    const body = await readBody(request);
    const code = String(body.code || '').trim().toUpperCase();
    const subtotal = Number(body.subtotal ?? 0);
    if (!code) return err('Kode voucher wajib diisi.', 422);
    const coupon = await env.DB.prepare('SELECT * FROM coupons WHERE UPPER(code) = ? AND is_active = 1').bind(code).first();
    if (!coupon) return err('Kode voucher tidak ditemukan atau sudah tidak aktif.', 422);
    if (coupon.expires_at && Date.parse(coupon.expires_at) <= Date.now()) {
      return err('Kode voucher ini sudah kedaluwarsa.', 422);
    }
    if (coupon.usage_limit != null && Number(coupon.used_count ?? 0) >= Number(coupon.usage_limit)) {
      return err('Kuota penggunaan voucher sudah habis.', 422);
    }
    if (subtotal < Number(coupon.min_order_amount ?? 0)) {
      return err(`Minimum belanja untuk voucher ini adalah Rp ${Number(coupon.min_order_amount)}.`, 422);
    }
    return ok(
      {
        code: coupon.code,
        title: coupon.title,
        discount_type: coupon.discount_type,
        discount_value: Number(coupon.discount_value),
        discount_amount: computeCouponDiscount(coupon, subtotal),
      },
      'Voucher berhasil diterapkan!'
    );
  }

  // Product Reviews
  if (method === 'POST' && (match = path.match(/^\/products\/(\d+)\/reviews$/))) {
    const productId = parseInt(match[1], 10);
    const prod = await env.DB.prepare('SELECT id FROM products WHERE id = ? AND is_active = 1').bind(productId).first();
    if (!prod) return err('Product not found.', 404);
    const body = await readBody(request);
    const rating = parseInt(body.rating, 10);
    if (!rating || rating < 1 || rating > 5) return err('Rating harus antara 1 sampai 5.', 422);
    const comment = body.comment ? String(body.comment).trim().slice(0, 1000) : null;
    const bought = await env.DB.prepare(
      "SELECT oi.id FROM order_items oi JOIN orders o ON o.id = oi.order_id WHERE o.user_id = ? AND o.status != 'cancelled' AND oi.product_id = ? LIMIT 1"
    )
      .bind(user.id, productId)
      .first();
    const ts = nowIso();
    const ins = await env.DB.prepare(
      'INSERT INTO product_reviews (product_id, user_id, reviewer_name, rating, comment, is_verified_purchase, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
    )
      .bind(productId, user.id, user.name, rating, comment, bought ? 1 : 0, ts, ts)
      .run();
    return ok(
      {
        id: ins.meta.last_row_id,
        reviewer_name: user.name,
        rating,
        comment,
        is_verified_purchase: Boolean(bought),
        created_at: ts,
      },
      'Ulasan berhasil dikirim.',
      201
    );
  }

  // Notifications
  if (method === 'GET' && path === '/notifications') {
    const rows = (
      await env.DB.prepare('SELECT * FROM app_notifications WHERE user_id = ? ORDER BY id DESC LIMIT 40').bind(user.id).all()
    ).results || [];
    const unreadRow = await env.DB.prepare('SELECT COUNT(*) AS cnt FROM app_notifications WHERE user_id = ? AND is_read = 0')
      .bind(user.id)
      .first();
    return ok({
      unread_count: Number(unreadRow?.cnt ?? 0),
      notifications: rows.map((n) => ({
        id: Number(n.id),
        type: n.type,
        title: n.title,
        message: n.message,
        reference_type: n.reference_type ?? null,
        reference_id: n.reference_id != null ? Number(n.reference_id) : null,
        is_read: Boolean(n.is_read),
        created_at: n.created_at,
      })),
    });
  }

  if (method === 'PATCH' && (match = path.match(/^\/notifications\/(\d+)\/read$/))) {
    const notifId = parseInt(match[1], 10);
    const notif = await env.DB.prepare('SELECT id, user_id FROM app_notifications WHERE id = ?').bind(notifId).first();
    if (!notif) return err('Notification not found.', 404);
    if (Number(notif.user_id) !== Number(user.id)) return err('Forbidden.', 403);
    await env.DB.prepare('UPDATE app_notifications SET is_read = 1, updated_at = ? WHERE id = ?').bind(nowIso(), notifId).run();
    return ok(null, 'Notification marked as read.');
  }

  if (method === 'POST' && path === '/notifications/read-all') {
    await env.DB.prepare('UPDATE app_notifications SET is_read = 1, updated_at = ? WHERE user_id = ? AND is_read = 0')
      .bind(nowIso(), user.id)
      .run();
    return ok(null, 'All notifications marked as read.');
  }

  // 7. Admin Routes
  if (path.startsWith('/admin')) {
    if (!isAdminUser(user)) return err('Forbidden. Admin access required.', 403);

    if (method === 'GET' && path === '/admin/me') return ok(formatUser(user));

    if (method === 'GET' && path === '/admin/dashboard') {
      const [
        customersRow,
        productsRow,
        categoriesRow,
        packagesRow,
        rentalsRow,
        ordersRow,
        bookingsRow,
        pendingOrdersRow,
        awaitOrdersRow,
        needsOrdersRow,
        pendingRentalsRow,
        awaitRentalsRow,
        needsRentalsRow,
        lowStockRow,
        activeCartsRow,
        totalSalesRow,
        rentalRevRow,
        pendingOrderRows,
        pendingRentalRows,
        recentOrderRows,
        lowStockItems,
        recentLogs,
      ] = await Promise.all([
        env.DB.prepare("SELECT COUNT(*) AS cnt FROM users u JOIN roles r ON r.id = u.role_id WHERE r.name = 'customer'").first(),
        env.DB.prepare('SELECT COUNT(*) AS cnt FROM products').first(),
        env.DB.prepare('SELECT COUNT(*) AS cnt FROM categories').first(),
        env.DB.prepare('SELECT COUNT(*) AS cnt FROM packages').first(),
        env.DB.prepare('SELECT COUNT(*) AS cnt FROM rental_items').first(),
        env.DB.prepare('SELECT COUNT(*) AS cnt FROM orders').first(),
        env.DB.prepare('SELECT COUNT(*) AS cnt FROM rental_bookings').first(),
        env.DB.prepare("SELECT COUNT(*) AS cnt FROM orders WHERE status = 'pending'").first(),
        env.DB.prepare("SELECT COUNT(*) AS cnt FROM orders WHERE status != 'cancelled' AND payment_status = 'awaiting_verification'").first(),
        env.DB.prepare("SELECT COUNT(*) AS cnt FROM orders WHERE status != 'cancelled' AND (status = 'pending' OR payment_status IN ('pending', 'awaiting_verification'))").first(),
        env.DB.prepare("SELECT COUNT(*) AS cnt FROM rental_bookings WHERE status = 'pending'").first(),
        env.DB.prepare("SELECT COUNT(*) AS cnt FROM rental_bookings WHERE status != 'cancelled' AND payment_status = 'awaiting_verification'").first(),
        env.DB.prepare("SELECT COUNT(*) AS cnt FROM rental_bookings WHERE status != 'cancelled' AND (status = 'pending' OR payment_status IN ('pending', 'awaiting_verification'))").first(),
        env.DB.prepare('SELECT COUNT(*) AS cnt FROM products WHERE stock <= low_stock_threshold').first(),
        env.DB.prepare("SELECT COUNT(*) AS cnt FROM carts WHERE status = 'active'").first(),
        env.DB.prepare("SELECT COALESCE(SUM(total_amount), 0) AS total FROM orders WHERE status != 'cancelled'").first(),
        env.DB.prepare("SELECT COALESCE(SUM(total_cost), 0) AS total FROM rental_bookings WHERE status IN ('confirmed', 'active', 'returned')").first(),
        env.DB.prepare(
          `SELECT * FROM orders
           WHERE status != 'cancelled' AND (status = 'pending' OR payment_status IN ('pending', 'awaiting_verification'))
           ORDER BY CASE WHEN payment_status = 'awaiting_verification' THEN 0 ELSE 1 END ASC, id DESC
           LIMIT 15`
        ).all(),
        env.DB.prepare(
          `SELECT * FROM rental_bookings
           WHERE status != 'cancelled' AND (status = 'pending' OR payment_status IN ('pending', 'awaiting_verification'))
           ORDER BY CASE WHEN payment_status = 'awaiting_verification' THEN 0 ELSE 1 END ASC, id DESC
           LIMIT 10`
        ).all(),
        env.DB.prepare('SELECT * FROM orders ORDER BY id DESC LIMIT 5').all(),
        env.DB.prepare('SELECT id, name, sku, stock, low_stock_threshold FROM products WHERE stock <= low_stock_threshold ORDER BY stock ASC LIMIT 6').all(),
        env.DB.prepare(
          'SELECT l.*, u.name AS admin_name FROM admin_activity_logs l LEFT JOIN users u ON u.id = l.admin_id ORDER BY l.id DESC LIMIT 8'
        ).all(),
      ]);

      const hydratedPendingOrders = await hydrateOrders(env, pendingOrderRows.results || []);
      const hydratedPendingRentals = await hydrateRentalBookings(env, pendingRentalRows.results || []);
      const hydratedRecentOrders = await hydrateOrders(env, recentOrderRows.results || []);

      return ok({
        statistics: {
          customers: Number(customersRow?.cnt ?? 0),
          products: Number(productsRow?.cnt ?? 0),
          categories: Number(categoriesRow?.cnt ?? 0),
          packages: Number(packagesRow?.cnt ?? 0),
          rental_items: Number(rentalsRow?.cnt ?? 0),
          orders: Number(ordersRow?.cnt ?? 0),
          rental_bookings: Number(bookingsRow?.cnt ?? 0),
          pending_orders: Number(pendingOrdersRow?.cnt ?? 0),
          awaiting_verification_orders: Number(awaitOrdersRow?.cnt ?? 0),
          needs_approval_orders: Number(needsOrdersRow?.cnt ?? 0),
          pending_rentals: Number(pendingRentalsRow?.cnt ?? 0),
          awaiting_verification_rentals: Number(awaitRentalsRow?.cnt ?? 0),
          needs_approval_rentals: Number(needsRentalsRow?.cnt ?? 0),
          low_stock_products: Number(lowStockRow?.cnt ?? 0),
          active_carts: Number(activeCartsRow?.cnt ?? 0),
          total_sales: Math.round(Number(totalSalesRow?.total ?? 0) * 100) / 100,
          rental_revenue: Math.round(Number(rentalRevRow?.total ?? 0) * 100) / 100,
        },
        pending_approvals: hydratedPendingOrders.map((o) => ({
          id: o.id,
          order_number: o.order_number,
          customer_name: o.customer_name,
          customer_email: o.customer_email,
          customer_phone: o.customer_phone,
          total_amount: o.total_amount,
          shipping_courier: o.shipping_courier,
          shipping_service: o.shipping_service,
          tracking_number: o.tracking_number,
          coupon_code: o.coupon_code,
          discount_amount: o.discount_amount,
          payment_method: o.payment_method,
          payment_status: o.payment_status,
          payment_reference: o.payment_reference,
          payment_proof_image: o.payment_proof_image,
          payment_confirmed_at: o.payment_confirmed_at,
          status: o.status,
          items_count: o.item_count,
          items: o.items,
          created_at: o.created_at,
        })),
        pending_rental_approvals: hydratedPendingRentals.map((b) => ({
          id: b.id,
          booking_number: b.booking_number,
          rental_item_name: b.rental_item?.name ?? null,
          customer_name: b.customer_name,
          customer_phone: b.customer_phone,
          start_date: b.start_date,
          end_date: b.end_date,
          duration_days: b.duration_days,
          quantity: b.quantity,
          total_cost: b.total_cost,
          payment_status: b.payment_status,
          payment_reference: b.payment_reference,
          payment_proof_image: b.payment_proof_image,
          payment_confirmed_at: b.payment_confirmed_at,
          status: b.status,
          created_at: b.created_at,
        })),
        recent_orders: hydratedRecentOrders.map((o) => ({
          id: o.id,
          order_number: o.order_number,
          customer_name: o.customer_name,
          total_amount: o.total_amount,
          payment_method: o.payment_method,
          payment_reference: o.payment_reference,
          status: o.status,
          payment_status: o.payment_status,
          created_at: o.created_at,
        })),
        low_stock_items: lowStockItems.results || [],
        recent_activity: (recentLogs.results || []).map((l) => ({
          id: Number(l.id),
          admin_name: l.admin_name ?? 'Admin',
          action: l.action,
          description: l.description,
          created_at: l.created_at,
        })),
      });
    }

    // Admin Carts Monitoring
    if (method === 'GET' && path === '/admin/carts') {
      const page = Math.max(1, parseInt(qs.get('page') || '1', 10));
      const perPage = Math.max(1, Math.min(50, parseInt(qs.get('per_page') || '20', 10)));
      const rows = await env.DB.prepare(
        `SELECT c.*, u.name AS customer_name, u.email AS customer_email
         FROM carts c JOIN users u ON u.id = c.user_id ORDER BY c.updated_at DESC LIMIT ? OFFSET ?`
      )
        .bind(perPage, (page - 1) * perPage)
        .all();
      const countRow = await env.DB.prepare('SELECT COUNT(*) AS cnt FROM carts').first();
      const list = [];
      for (const c of rows.results || []) {
        const built = await buildCartPayload(env, Number(c.user_id));
        list.push({
          id: Number(c.id),
          status: c.status,
          customer: { id: Number(c.user_id), name: c.customer_name, email: c.customer_email },
          item_count: built.item_count,
          estimated_total: built.total,
        });
      }
      const meta = paginateMeta(Number(countRow?.cnt ?? 0), page, perPage);
      return ok({ ...meta, data: list }, null, 200, { meta });
    }

    // Admin Activity Logs
    if (method === 'GET' && path === '/admin/activity-logs') {
      const page = Math.max(1, parseInt(qs.get('page') || '1', 10));
      const perPage = Math.max(1, Math.min(50, parseInt(qs.get('per_page') || '20', 10)));
      const countRow = await env.DB.prepare('SELECT COUNT(*) AS cnt FROM admin_activity_logs').first();
      const rows = await env.DB.prepare(
        `SELECT l.*, u.name AS admin_name, u.email AS admin_email
         FROM admin_activity_logs l LEFT JOIN users u ON u.id = l.admin_id
         ORDER BY l.id DESC LIMIT ? OFFSET ?`
      )
        .bind(perPage, (page - 1) * perPage)
        .all();
      const list = (rows.results || []).map((l) => ({
        id: Number(l.id),
        action: l.action,
        description: l.description,
        admin: { id: l.admin_id ? Number(l.admin_id) : null, name: l.admin_name ?? 'Admin', email: l.admin_email ?? null },
        created_at: l.created_at,
      }));
      const meta = paginateMeta(Number(countRow?.cnt ?? 0), page, perPage);
      return ok({ ...meta, data: list }, null, 200, { meta });
    }

    // Admin Orders
    if (method === 'GET' && path === '/admin/orders') {
      const page = Math.max(1, parseInt(qs.get('page') || '1', 10));
      const perPage = Math.max(1, Math.min(100, parseInt(qs.get('per_page') || '20', 10)));
      const search = (qs.get('search') || '').trim();
      const status = (qs.get('status') || '').trim();
      const paymentStatus = (qs.get('payment_status') || '').trim();
      const needsApproval = qs.get('needs_approval') === '1' || qs.get('needs_approval') === 'true';

      const where = ['1=1'];
      const params = [];
      if (search) {
        where.push('(o.order_number LIKE ? OR o.customer_name LIKE ? OR u.name LIKE ? OR u.email LIKE ?)');
        params.push(`%${search}%`, `%${search}%`, `%${search}%`, `%${search}%`);
      }
      if (status) {
        where.push('o.status = ?');
        params.push(status);
      }
      if (paymentStatus) {
        where.push('o.payment_status = ?');
        params.push(paymentStatus);
      }
      if (needsApproval) {
        where.push("o.status != 'cancelled' AND (o.status = 'pending' OR o.payment_status IN ('pending', 'awaiting_verification'))");
      }

      const orderSql = needsApproval
        ? "CASE WHEN o.payment_status = 'awaiting_verification' THEN 0 WHEN o.status = 'pending' THEN 1 ELSE 2 END ASC, o.id DESC"
        : 'o.id DESC';
      const whereClause = where.join(' AND ');

      const countRow = await env.DB.prepare(
        `SELECT COUNT(*) AS cnt FROM orders o LEFT JOIN users u ON u.id = o.user_id WHERE ${whereClause}`
      )
        .bind(...params)
        .first();
      const rows = await env.DB.prepare(
        `SELECT o.* FROM orders o LEFT JOIN users u ON u.id = o.user_id WHERE ${whereClause} ORDER BY ${orderSql} LIMIT ? OFFSET ?`
      )
        .bind(...params, perPage, (page - 1) * perPage)
        .all();

      const hydrated = await hydrateOrders(env, rows.results || []);
      const meta = paginateMeta(Number(countRow?.cnt ?? 0), page, perPage);
      return ok({ ...meta, data: hydrated }, null, 200, { meta });
    }

    if (method === 'GET' && (match = path.match(/^\/admin\/orders\/(\d+)$/))) {
      const order = await env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(parseInt(match[1], 10)).first();
      if (!order) return err('Order not found.', 404);
      const [hydrated] = await hydrateOrders(env, [order]);
      return ok(hydrated);
    }

    if (method === 'PATCH' && (match = path.match(/^\/admin\/orders\/(\d+)\/status$/))) {
      const orderId = parseInt(match[1], 10);
      const body = await readBody(request);
      const newStatus = String(body.status || '').trim();
      if (!['pending', 'paid', 'processing', 'shipped', 'completed', 'cancelled'].includes(newStatus)) {
        return err('Invalid order status.', 422);
      }

      const order = await env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(orderId).first();
      if (!order) return err('Order not found.', 404);

      const oldStatus = order.status;
      const oldPayment = order.payment_status;
      const newPaymentStatus = body.payment_status
        ? String(body.payment_status).trim()
        : newStatus === 'paid'
          ? 'paid'
          : newStatus === 'cancelled' && oldPayment !== 'paid'
            ? 'failed'
            : oldPayment;

      const restoreStmts = [];
      if (newStatus === 'cancelled' && oldStatus !== 'cancelled') {
        const items = (await env.DB.prepare('SELECT * FROM order_items WHERE order_id = ?').bind(orderId).all()).results || [];
        for (const it of items) {
          if (it.product_id) {
            restoreStmts.push(env.DB.prepare('UPDATE products SET stock = stock + ? WHERE id = ?').bind(Number(it.quantity), it.product_id));
          }
          if (it.package_id) {
            restoreStmts.push(env.DB.prepare('UPDATE packages SET stock = stock + ? WHERE id = ?').bind(Number(it.quantity), it.package_id));
          }
        }
      }

      const ts = nowIso();
      const nextTracking = body.tracking_number ? String(body.tracking_number).trim() : order.tracking_number ?? null;
      const nextCourier = body.shipping_courier ? String(body.shipping_courier).trim() : order.shipping_courier ?? null;
      const nextService = body.shipping_service ? String(body.shipping_service).trim() : order.shipping_service ?? null;
      const nextShippedAt = order.shipped_at ?? (newStatus === 'shipped' ? ts : null);

      await env.DB.batch([
        ...restoreStmts,
        env.DB.prepare(
          'UPDATE orders SET status = ?, payment_status = ?, tracking_number = ?, shipping_courier = ?, shipping_service = ?, shipped_at = ?, updated_at = ? WHERE id = ?'
        ).bind(newStatus, newPaymentStatus, nextTracking, nextCourier, nextService, nextShippedAt, ts, orderId),
      ]);

      if (newPaymentStatus === 'paid' && oldPayment !== 'paid') {
        await notifyUser(
          env,
          order.user_id,
          'order_paid',
          'Pembayaran Diverifikasi',
          `Pembayaran untuk pesanan ${order.order_number} telah diverifikasi oleh admin.`,
          'order',
          orderId
        );
      } else if (newStatus !== oldStatus) {
        const msgMap = {
          processing: `Pesanan ${order.order_number} sedang dikemas oleh tim ScaleVerse Studio.`,
          shipped: `Pesanan ${order.order_number} telah dikirim${nextTracking ? ` (Resi: ${nextTracking})` : ''}.`,
          completed: `Pesanan ${order.order_number} telah selesai. Terima kasih telah berbelanja!`,
          cancelled: `Pesanan ${order.order_number} dibatalkan dan stok dikembalikan.`,
        };
        if (msgMap[newStatus]) {
          await notifyUser(env, order.user_id, `order_${newStatus}`, `Update Pesanan ${order.order_number}`, msgMap[newStatus], 'order', orderId);
        }
      }

      const methodLabel = String(order.payment_method || 'qris').toUpperCase();
      const desc =
        newPaymentStatus === 'paid' && oldPayment !== 'paid'
          ? `${user.name} approved ${methodLabel} payment & accepted order ${order.order_number} (status: ${newStatus}).`
          : newStatus === 'cancelled' && oldStatus !== 'cancelled'
            ? `${user.name} rejected/cancelled order ${order.order_number} (${methodLabel}, payment_status: ${newPaymentStatus}).`
            : `${user.name} updated order ${order.order_number} from ${oldStatus} to ${newStatus}.`;

      await logActivity(
        env,
        user.id,
        'update_order_status',
        'Order',
        orderId,
        desc,
        { status: oldStatus, payment_status: oldPayment },
        { status: newStatus, payment_status: newPaymentStatus },
        request
      );

      const updated = await env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(orderId).first();
      const [hydrated] = await hydrateOrders(env, [updated]);
      return ok(hydrated, 'Order status updated.');
    }

    // Admin Categories CRUD
    if (method === 'GET' && path === '/admin/categories') {
      const rows = await env.DB.prepare(
        `SELECT c.*, (SELECT COUNT(*) FROM products p WHERE p.category_id = c.id) AS products_count
         FROM categories c ORDER BY c.id DESC`
      ).all();
      return ok((rows.results || []).map(formatCategory));
    }
    if (method === 'POST' && path === '/admin/categories') {
      const body = await readBody(request);
      const name = String(body.name || '').trim();
      if (!name) return err('Category name is required.', 422);
      const slug = slugify(body.slug || name);
      const dup = await env.DB.prepare('SELECT id FROM categories WHERE name = ? OR slug = ?').bind(name, slug).first();
      if (dup) return err('Category name or slug already exists.', 422);
      const ts = nowIso();
      const ins = await env.DB.prepare(
        'INSERT INTO categories (name, slug, description, image_url, is_active, created_at, updated_at) VALUES (?, ?, ?, ?, 1, ?, ?)'
      )
        .bind(name, slug, body.description ?? null, body.image_url ?? null, ts, ts)
        .run();
      await logActivity(env, user.id, 'create_category', 'Category', ins.meta.last_row_id, `${user.name} created category ${name}.`, null, null, request);
      const created = await env.DB.prepare('SELECT * FROM categories WHERE id = ?').bind(ins.meta.last_row_id).first();
      return ok(formatCategory(created), 'Category created.', 201);
    }
    if ((method === 'PUT' || method === 'PATCH') && (match = path.match(/^\/admin\/categories\/(\d+)$/))) {
      const catId = parseInt(match[1], 10);
      const body = await readBody(request);
      const existing = await env.DB.prepare('SELECT * FROM categories WHERE id = ?').bind(catId).first();
      if (!existing) return err('Category not found.', 404);
      const name = String(body.name || existing.name).trim();
      const slug = slugify(body.slug || name);
      await env.DB.prepare('UPDATE categories SET name = ?, slug = ?, description = ?, updated_at = ? WHERE id = ?')
        .bind(name, slug, body.description ?? existing.description, nowIso(), catId)
        .run();
      await logActivity(env, user.id, 'update_category', 'Category', catId, `${user.name} updated category ${name}.`, null, null, request);
      const updated = await env.DB.prepare('SELECT * FROM categories WHERE id = ?').bind(catId).first();
      return ok(formatCategory(updated), 'Category updated.');
    }
    if (method === 'DELETE' && (match = path.match(/^\/admin\/categories\/(\d+)$/))) {
      const catId = parseInt(match[1], 10);
      const used = await env.DB.prepare('SELECT COUNT(*) AS cnt FROM products WHERE category_id = ?').bind(catId).first();
      if (Number(used?.cnt ?? 0) > 0) return err('Cannot delete category that is still used by products.', 422);
      await env.DB.prepare('DELETE FROM categories WHERE id = ?').bind(catId).run();
      await logActivity(env, user.id, 'delete_category', 'Category', catId, `${user.name} deleted category #${catId}.`, null, null, request);
      return ok(null, 'Category deleted.');
    }

    // Admin Products CRUD
    if (method === 'GET' && path === '/admin/products') {
      const search = (qs.get('search') || '').trim();
      const lowStock = qs.get('low_stock') === '1';
      const where = ['1=1'];
      const params = [];
      if (search) {
        where.push('(name LIKE ? OR sku LIKE ? OR series LIKE ?)');
        params.push(`%${search}%`, `%${search}%`, `%${search}%`);
      }
      if (lowStock) where.push('stock <= low_stock_threshold');
      const rows = await env.DB.prepare(`SELECT * FROM products WHERE ${where.join(' AND ')} ORDER BY id DESC LIMIT 50`)
        .bind(...params)
        .all();
      return ok(await hydrateProducts(env, rows.results || []));
    }
    if (method === 'POST' && path === '/admin/products') {
      const body = await readBody(request);
      const name = String(body.name || '').trim();
      const sku = String(body.sku || '').trim();
      if (!name || !sku || body.category_id == null) return err('Category, name, and SKU are required.', 422);
      const slug = slugify(`${name}-${randomCode(4)}`);
      const ts = nowIso();
      const ins = await env.DB.prepare(
        `INSERT INTO products (category_id, name, slug, sku, series, manufacturer, scale, product_type, description, price, compare_at_price, stock, is_featured, is_active, created_at, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      )
        .bind(
          parseInt(body.category_id, 10),
          name,
          slug,
          sku,
          body.series ?? null,
          body.manufacturer ?? null,
          body.scale ?? null,
          body.product_type ?? 'anime_figure',
          body.description ?? null,
          Number(body.price ?? 0),
          body.compare_at_price != null ? Number(body.compare_at_price) : null,
          parseInt(body.stock ?? 0, 10),
          body.is_featured ? 1 : 0,
          body.is_active === false ? 0 : 1,
          ts,
          ts
        )
        .run();
      if (body.image_url) {
        await env.DB.prepare('INSERT INTO product_images (product_id, image_url, is_primary, sort_order, created_at) VALUES (?, ?, 1, 0, ?)')
          .bind(ins.meta.last_row_id, String(body.image_url).trim(), ts)
          .run();
      }
      const created = await env.DB.prepare('SELECT * FROM products WHERE id = ?').bind(ins.meta.last_row_id).first();
      const [hydrated] = await hydrateProducts(env, [created]);
      return ok(hydrated, 'Product created.', 201);
    }
    if ((method === 'PUT' || method === 'PATCH') && (match = path.match(/^\/admin\/products\/(\d+)$/))) {
      const prodId = parseInt(match[1], 10);
      const body = await readBody(request);
      const existing = await env.DB.prepare('SELECT * FROM products WHERE id = ?').bind(prodId).first();
      if (!existing) return err('Product not found.', 404);
      const ts = nowIso();
      await env.DB.prepare(
        `UPDATE products SET category_id = ?, name = ?, sku = ?, series = ?, scale = ?, product_type = ?, description = ?, price = ?, compare_at_price = ?, stock = ?, is_featured = ?, is_active = ?, updated_at = ? WHERE id = ?`
      )
        .bind(
          body.category_id != null ? parseInt(body.category_id, 10) : existing.category_id,
          body.name ?? existing.name,
          body.sku ?? existing.sku,
          body.series ?? existing.series,
          body.scale ?? existing.scale,
          body.product_type ?? existing.product_type,
          body.description ?? existing.description,
          body.price != null ? Number(body.price) : existing.price,
          body.compare_at_price !== undefined ? (body.compare_at_price != null ? Number(body.compare_at_price) : null) : existing.compare_at_price,
          body.stock != null ? parseInt(body.stock, 10) : existing.stock,
          body.is_featured !== undefined ? (body.is_featured ? 1 : 0) : existing.is_featured,
          body.is_active !== undefined ? (body.is_active ? 1 : 0) : existing.is_active,
          ts,
          prodId
        )
        .run();
      if (body.image_url) {
        await env.DB.prepare('DELETE FROM product_images WHERE product_id = ?').bind(prodId).run();
        await env.DB.prepare('INSERT INTO product_images (product_id, image_url, is_primary, sort_order, created_at) VALUES (?, ?, 1, 0, ?)')
          .bind(prodId, String(body.image_url).trim(), ts)
          .run();
      }
      const updated = await env.DB.prepare('SELECT * FROM products WHERE id = ?').bind(prodId).first();
      const [hydrated] = await hydrateProducts(env, [updated]);
      return ok(hydrated, 'Product updated.');
    }
    if (method === 'PATCH' && (match = path.match(/^\/admin\/products\/(\d+)\/stock$/))) {
      const prodId = parseInt(match[1], 10);
      const body = await readBody(request);
      const stock = Math.max(0, parseInt(body.stock ?? 0, 10));
      await env.DB.prepare('UPDATE products SET stock = ?, updated_at = ? WHERE id = ?').bind(stock, nowIso(), prodId).run();
      const updated = await env.DB.prepare('SELECT * FROM products WHERE id = ?').bind(prodId).first();
      const [hydrated] = await hydrateProducts(env, [updated]);
      return ok(hydrated, 'Stock updated.');
    }
    if (method === 'DELETE' && (match = path.match(/^\/admin\/products\/(\d+)$/))) {
      await env.DB.prepare('DELETE FROM products WHERE id = ?').bind(parseInt(match[1], 10)).run();
      return ok(null, 'Product deleted.');
    }

    // Admin Packages CRUD
    if (method === 'GET' && path === '/admin/packages') {
      const rows = await env.DB.prepare('SELECT * FROM packages ORDER BY id DESC LIMIT 50').all();
      return ok(await hydratePackages(env, rows.results || []));
    }
    if (method === 'POST' && path === '/admin/packages') {
      const body = await readBody(request);
      const name = String(body.name || '').trim();
      const sku = String(body.sku || '').trim();
      if (!name || !sku) return err('Name and SKU are required.', 422);
      const ts = nowIso();
      const ins = await env.DB.prepare(
        `INSERT INTO packages (category_id, name, slug, sku, package_type, description, image_url, price, compare_at_price, stock, availability_status, preorder_estimate, is_featured, is_active, created_at, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      )
        .bind(
          body.category_id ?? 5,
          name,
          slugify(`${name}-${randomCode(4)}`),
          sku,
          body.package_type ?? 'character_diorama',
          body.description ?? null,
          body.image_url ?? null,
          Number(body.price ?? 0),
          body.compare_at_price != null ? Number(body.compare_at_price) : null,
          parseInt(body.stock ?? 0, 10),
          body.availability_status ?? 'ready_stock',
          body.preorder_estimate ?? null,
          body.is_featured ? 1 : 0,
          body.is_active === false ? 0 : 1,
          ts,
          ts
        )
        .run();
      for (const comp of body.components || []) {
        await env.DB.prepare(
          'INSERT INTO package_components (package_id, product_id, component_name, component_type, quantity, created_at) VALUES (?, ?, ?, ?, ?, ?)'
        )
          .bind(ins.meta.last_row_id, comp.product_id ?? null, comp.component_name, comp.component_type ?? 'figure', parseInt(comp.quantity ?? 1, 10), ts)
          .run();
      }
      const created = await env.DB.prepare('SELECT * FROM packages WHERE id = ?').bind(ins.meta.last_row_id).first();
      const [hydrated] = await hydratePackages(env, [created]);
      return ok(hydrated, 'Package created.', 201);
    }
    if ((method === 'PUT' || method === 'PATCH') && (match = path.match(/^\/admin\/packages\/(\d+)$/))) {
      const pkgId = parseInt(match[1], 10);
      const body = await readBody(request);
      const existing = await env.DB.prepare('SELECT * FROM packages WHERE id = ?').bind(pkgId).first();
      if (!existing) return err('Package not found.', 404);
      const ts = nowIso();
      await env.DB.prepare(
        `UPDATE packages SET name = ?, sku = ?, package_type = ?, description = ?, image_url = ?, price = ?, stock = ?, availability_status = ?, preorder_estimate = ?, is_featured = ?, updated_at = ? WHERE id = ?`
      )
        .bind(
          body.name ?? existing.name,
          body.sku ?? existing.sku,
          body.package_type ?? existing.package_type,
          body.description ?? existing.description,
          body.image_url ?? existing.image_url,
          body.price != null ? Number(body.price) : existing.price,
          body.stock != null ? parseInt(body.stock, 10) : existing.stock,
          body.availability_status ?? existing.availability_status,
          body.preorder_estimate ?? existing.preorder_estimate,
          body.is_featured !== undefined ? (body.is_featured ? 1 : 0) : existing.is_featured,
          ts,
          pkgId
        )
        .run();
      if (Array.isArray(body.components)) {
        await env.DB.prepare('DELETE FROM package_components WHERE package_id = ?').bind(pkgId).run();
        for (const comp of body.components) {
          await env.DB.prepare(
            'INSERT INTO package_components (package_id, product_id, component_name, component_type, quantity, created_at) VALUES (?, ?, ?, ?, ?, ?)'
          )
            .bind(pkgId, comp.product_id ?? null, comp.component_name, comp.component_type ?? 'figure', parseInt(comp.quantity ?? 1, 10), ts)
            .run();
        }
      }
      const updated = await env.DB.prepare('SELECT * FROM packages WHERE id = ?').bind(pkgId).first();
      const [hydrated] = await hydratePackages(env, [updated]);
      return ok(hydrated, 'Package updated.');
    }
    if (method === 'DELETE' && (match = path.match(/^\/admin\/packages\/(\d+)$/))) {
      await env.DB.prepare('DELETE FROM packages WHERE id = ?').bind(parseInt(match[1], 10)).run();
      return ok(null, 'Package deleted.');
    }

    // Admin Rentals CRUD & Bookings
    if (method === 'GET' && path === '/admin/rentals') {
      const rows = await env.DB.prepare('SELECT * FROM rental_items ORDER BY id DESC LIMIT 50').all();
      return ok(await hydrateRentals(env, rows.results || []));
    }
    if (method === 'POST' && path === '/admin/rentals') {
      const body = await readBody(request);
      const name = String(body.name || '').trim();
      const sku = String(body.sku || '').trim();
      if (!name || !sku) return err('Name and SKU are required.', 422);
      const ts = nowIso();
      const ins = await env.DB.prepare(
        `INSERT INTO rental_items (category_id, name, slug, sku, series, scale, description, image_url, daily_rate, deposit_amount, total_units, is_featured, is_active, created_at, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      )
        .bind(
          body.category_id ?? 1,
          name,
          slugify(`${name}-${randomCode(4)}`),
          sku,
          body.series ?? null,
          body.scale ?? null,
          body.description ?? null,
          body.image_url ?? null,
          Number(body.daily_rate ?? 0),
          Number(body.deposit_amount ?? 0),
          parseInt(body.total_units ?? 1, 10),
          body.is_featured ? 1 : 0,
          1,
          ts,
          ts
        )
        .run();
      const created = await env.DB.prepare('SELECT * FROM rental_items WHERE id = ?').bind(ins.meta.last_row_id).first();
      const [hydrated] = await hydrateRentals(env, [created]);
      return ok(hydrated, 'Rental item created.', 201);
    }
    if ((method === 'PUT' || method === 'PATCH') && (match = path.match(/^\/admin\/rentals\/(\d+)$/))) {
      const id = parseInt(match[1], 10);
      const body = await readBody(request);
      const existing = await env.DB.prepare('SELECT * FROM rental_items WHERE id = ?').bind(id).first();
      if (!existing) return err('Rental item not found.', 404);
      await env.DB.prepare(
        'UPDATE rental_items SET name = ?, sku = ?, series = ?, scale = ?, daily_rate = ?, deposit_amount = ?, total_units = ?, image_url = ?, description = ?, is_featured = ?, updated_at = ? WHERE id = ?'
      )
        .bind(
          body.name ?? existing.name,
          body.sku ?? existing.sku,
          body.series ?? existing.series,
          body.scale ?? existing.scale,
          body.daily_rate != null ? Number(body.daily_rate) : existing.daily_rate,
          body.deposit_amount != null ? Number(body.deposit_amount) : existing.deposit_amount,
          body.total_units != null ? parseInt(body.total_units, 10) : existing.total_units,
          body.image_url ?? existing.image_url,
          body.description ?? existing.description,
          body.is_featured !== undefined ? (body.is_featured ? 1 : 0) : existing.is_featured,
          nowIso(),
          id
        )
        .run();
      const updated = await env.DB.prepare('SELECT * FROM rental_items WHERE id = ?').bind(id).first();
      const [hydrated] = await hydrateRentals(env, [updated]);
      return ok(hydrated, 'Rental item updated.');
    }
    if (method === 'DELETE' && (match = path.match(/^\/admin\/rentals\/(\d+)$/))) {
      await env.DB.prepare('DELETE FROM rental_items WHERE id = ?').bind(parseInt(match[1], 10)).run();
      return ok(null, 'Rental item deleted.');
    }

    if (method === 'GET' && path === '/admin/rental-bookings') {
      const status = (qs.get('status') || '').trim();
      const paymentStatus = (qs.get('payment_status') || '').trim();
      const where = ['1=1'];
      const params = [];
      if (status) {
        where.push('status = ?');
        params.push(status);
      }
      if (paymentStatus) {
        where.push('payment_status = ?');
        params.push(paymentStatus);
      }
      const rows = await env.DB.prepare(
        `SELECT * FROM rental_bookings WHERE ${where.join(' AND ')} ORDER BY id DESC LIMIT 50`
      )
        .bind(...params)
        .all();
      return ok(await hydrateRentalBookings(env, rows.results || []));
    }

    if (method === 'PATCH' && (match = path.match(/^\/admin\/rental-bookings\/(\d+)\/status$/))) {
      const id = parseInt(match[1], 10);
      const body = await readBody(request);
      const newStatus = String(body.status || '').trim();
      if (!['pending', 'confirmed', 'active', 'returned', 'cancelled'].includes(newStatus)) {
        return err('Invalid rental status.', 422);
      }
      const b = await env.DB.prepare('SELECT * FROM rental_bookings WHERE id = ?').bind(id).first();
      if (!b) return err('Rental booking not found.', 404);

      const oldStatus = b.status;
      const oldPayment = b.payment_status;
      if (ACTIVE_RENTAL_STATUSES.includes(newStatus) && !ACTIVE_RENTAL_STATUSES.includes(oldStatus)) {
        const item = await env.DB.prepare('SELECT total_units FROM rental_items WHERE id = ?').bind(b.rental_item_id).first();
        const reserved = await getBookedUnits(env, b.rental_item_id, b.start_date, b.end_date, id);
        const avail = Math.max(0, Number(item?.total_units ?? 0) - reserved);
        if (avail < Number(b.quantity)) {
          return err(`Cannot restore booking: only ${avail} unit(s) available for those dates.`, 422);
        }
      }

      const newPaymentStatus = body.payment_status
        ? String(body.payment_status).trim()
        : newStatus === 'cancelled' && oldPayment !== 'paid'
          ? 'failed'
          : oldPayment;
      const ts = nowIso();
      await env.DB.prepare(
        `UPDATE rental_bookings SET status = ?, payment_status = ?, admin_notes = COALESCE(?, admin_notes),
         confirmed_at = CASE WHEN ? = 'confirmed' AND confirmed_at IS NULL THEN ? ELSE confirmed_at END,
         returned_at = CASE WHEN ? = 'returned' AND returned_at IS NULL THEN ? ELSE returned_at END,
         updated_at = ? WHERE id = ?`
      )
        .bind(newStatus, newPaymentStatus, body.admin_notes ?? null, newStatus, ts, newStatus, ts, ts, id)
        .run();

      const desc =
        newPaymentStatus === 'paid' && oldPayment !== 'paid'
          ? `${user.name} approved payment & updated rental ${b.booking_number} to ${newStatus}.`
          : `${user.name} updated rental ${b.booking_number} from ${oldStatus} to ${newStatus} (payment: ${newPaymentStatus}).`;
      await logActivity(env, user.id, 'update_rental_status', 'RentalBooking', id, desc, { status: oldStatus, payment_status: oldPayment }, { status: newStatus, payment_status: newPaymentStatus }, request);

      if (newPaymentStatus === 'paid' && oldPayment !== 'paid') {
        await notifyUser(
          env,
          b.user_id,
          'rental_paid',
          'Pembayaran Sewa Diverifikasi',
          `Pembayaran untuk booking rental ${b.booking_number} telah diverifikasi.`,
          'rental_booking',
          id
        );
      } else if (newStatus !== oldStatus) {
        const msgMap = {
          confirmed: `Booking rental ${b.booking_number} telah dikonfirmasi siap dipakai.`,
          active: `Masa sewa untuk booking ${b.booking_number} sedang berlangsung.`,
          returned: `Pengembalian booking ${b.booking_number} telah selesai dicatat.`,
          cancelled: `Booking rental ${b.booking_number} dibatalkan.`,
        };
        if (msgMap[newStatus]) {
          await notifyUser(env, b.user_id, `rental_${newStatus}`, `Update Rental ${b.booking_number}`, msgMap[newStatus], 'rental_booking', id);
        }
      }

      const updated = await env.DB.prepare('SELECT * FROM rental_bookings WHERE id = ?').bind(id).first();
      const [hydrated] = await hydrateRentalBookings(env, [updated]);
      return ok(hydrated, 'Rental booking status updated.');
    }
  }

  return err('Endpoint not found.', 404);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname.startsWith('/api/v1')) {
      try {
        return await handleApi(request, env, url);
      } catch (e) {
        return err(`Server error: ${e.message || String(e)}`, 500);
      }
    }
    return env.ASSETS.fetch(request);
  },
};
