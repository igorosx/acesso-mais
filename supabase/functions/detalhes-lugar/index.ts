const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

const JSON_HEADERS = { ...CORS, 'Content-Type': 'application/json' };

// Tetos para ficar dentro da cota gratuita do Google (1.000/mês nesta chamada).
const LIMITE_DIA = 30;
const LIMITE_MES = 900;

async function reservarDetalhes(): Promise<boolean | null> {
  const url = Deno.env.get('SUPABASE_URL');
  const chave = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !chave) return null;

  const r = await fetch(`${url}/rest/v1/rpc/reservar_uso_google`, {
    method: 'POST',
    headers: {
      apikey: chave,
      Authorization: `Bearer ${chave}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      p_tipo: 'detalhes',
      p_limite_dia: LIMITE_DIA,
      p_limite_mes: LIMITE_MES,
    }),
  });
  if (!r.ok) return null;
  return (await r.json()) === true;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS });
  }

  try {
    const corpo = await req.json();
    const id = String(corpo.id ?? '').trim();

    if (!/^[A-Za-z0-9_-]{10,200}$/.test(id)) {
      return new Response(JSON.stringify({ erro: 'id_invalido' }), {
        status: 400,
        headers: JSON_HEADERS,
      });
    }

    const liberado = await reservarDetalhes();
    if (liberado === null) {
      return new Response(JSON.stringify({ erro: 'contador_indisponivel' }), {
        status: 503,
        headers: JSON_HEADERS,
      });
    }
    if (!liberado) {
      return new Response(JSON.stringify({ erro: 'limite_atingido' }), {
        status: 429,
        headers: JSON_HEADERS,
      });
    }

    const resposta = await fetch(
      `https://places.googleapis.com/v1/places/${id}?languageCode=pt-BR&regionCode=BR`,
      {
        headers: {
          'X-Goog-Api-Key': Deno.env.get('GOOGLE_PLACES_API_KEY') ?? '',
          'X-Goog-FieldMask': 'nationalPhoneNumber,internationalPhoneNumber',
        },
      },
    );

    if (!resposta.ok) {
      const detalhe = await resposta.text();
      return new Response(
        JSON.stringify({ erro: 'Falha na consulta', detalhe }),
        { status: 502, headers: JSON_HEADERS },
      );
    }

    const dados = await resposta.json();
    const nacional: string | null = dados.nationalPhoneNumber ?? null;
    const internacional: string | null = dados.internationalPhoneNumber ?? null;
    const digitos = internacional ? internacional.replace(/\D/g, '') : null;

    // Celular brasileiro: 55 + DDD (2) + 9 dígitos começando com 9 = 13 dígitos.
    const whatsapp = !!digitos &&
      digitos.startsWith('55') &&
      digitos.length === 13 &&
      digitos[4] === '9';

    return new Response(
      JSON.stringify({
        telefone: nacional ?? internacional,
        digitos,
        whatsapp,
      }),
      { headers: JSON_HEADERS },
    );
  } catch (e) {
    return new Response(JSON.stringify({ erro: String(e) }), {
      status: 500,
      headers: JSON_HEADERS,
    });
  }
});
