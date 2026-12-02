const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Content-Type': 'application/json',
};

const response = (value: unknown, status = 200) =>
  new Response(JSON.stringify(value), { headers, status });

const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

async function readJsonBody(body: ReadableStream<Uint8Array> | null, limit = 4096) {
  if (!body) throw new Error('Empty body');
  const reader = body.getReader();
  const chunks: Uint8Array[] = [];
  let total = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    total += value.byteLength;
    if (total > limit) throw new Error('Payload too large');
    chunks.push(value);
  }
  const merged = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    merged.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return JSON.parse(new TextDecoder().decode(merged));
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') return new Response(null, { headers, status: 204 });
  if (req.method !== 'POST') return response({ message: 'Method is not supported.' }, 405);

  const authorization = req.headers.get('Authorization');
  if (!authorization?.startsWith('Bearer ')) {
    return response({ message: 'Sign in as an administrator.' }, 401);
  }

  const url = Deno.env.get('SUPABASE_URL');
  const key = Deno.env.get('SUPABASE_ANON_KEY');
  const service = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key || !service) {
    return response({ message: 'Admin account provisioning is not configured.' }, 503);
  }

  let email = '';
  let password = '';
  let fullName = '';
  let reason = 'Created via Web Admin';
  try {
    const data = await readJsonBody(req.body);
    email = typeof data.email === 'string' ? data.email.trim().toLowerCase() : '';
    password = typeof data.password === 'string' ? data.password : '';
    fullName = typeof data.full_name === 'string' ? data.full_name.trim() : '';
    const rawReason = typeof data.reason === 'string' ? data.reason.trim() : '';
    if (rawReason) reason = rawReason;
  } catch {
    return response({ message: 'Enter valid account details.' }, 400);
  }

  if (!emailPattern.test(email) || email.length > 160) {
    return response({ message: 'Enter a valid email address.' }, 422);
  }
  if (password.length < 8 || password.length > 72) {
    return response({ message: 'Password must be 8 to 72 characters.' }, 422);
  }
  if (fullName.length > 100) {
    return response({ message: 'Display name must be 100 characters or less.' }, 422);
  }
  if (reason.length > 500) {
    return response({ message: 'Reason must be 500 characters or less.' }, 422);
  }

  const signal = AbortSignal.timeout(20_000);
  const rpc = (name: string, body: unknown) =>
    fetch(`${url}/rest/v1/rpc/${name}`, {
      method: 'POST',
      signal,
      headers: {
        'Content-Type': 'application/json',
        Authorization: authorization,
        apikey: key,
      },
      body: JSON.stringify(body),
    });

  try {
    const check = await rpc('ecosort_admin_accounts', {});
    if (!check.ok) {
      return response({ message: 'Administrator access is required.' }, 403);
    }
    const accounts = await check.json();
    if (accounts?.canManage !== true) {
      return response({ message: 'Administrator owner access is required.' }, 403);
    }

    const createRes = await fetch(`${url}/auth/v1/admin/users`, {
      method: 'POST',
      signal,
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${service}`,
        apikey: service,
      },
      body: JSON.stringify({
        email,
        password,
        email_confirm: true,
        user_metadata: fullName ? { full_name: fullName } : {},
      }),
    });

    const createdPayload = await createRes.json().catch(() => null);
    if (!createRes.ok || !createdPayload?.id) {
      const code = String(createdPayload?.error_code ?? createdPayload?.code ?? '');
      const msg = String(createdPayload?.msg ?? createdPayload?.message ?? '');
      if (
        createRes.status === 422 ||
        code === 'email_exists' ||
        msg.toLowerCase().includes('already')
      ) {
        return response(
          {
            message:
              'An account with this email already exists. Use Grant Admin by UUID instead.',
          },
          409,
        );
      }
      return response(
        { message: 'Could not create the administrator account.' },
        422,
      );
    }

    const userId = String(createdPayload.id);
    const grantRes = await rpc('ecosort_admin_role', {
      target: userId,
      enabled: true,
      change_reason: reason,
    });

    if (!grantRes.ok) {
      await fetch(`${url}/auth/v1/admin/users/${userId}`, {
        method: 'DELETE',
        signal,
        headers: {
          Authorization: `Bearer ${service}`,
          apikey: service,
        },
      }).catch(() => null);
      return response(
        { message: 'Account created but admin role could not be granted.' },
        422,
      );
    }

    return response({ id: userId, email: createdPayload.email ?? email }, 200);
  } catch {
    return response({ message: 'The request timed out. Please retry.' }, 504);
  }
});
