const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

const JSON_HEADERS = { ...CORS, 'Content-Type': 'application/json' };

// Tetos para ficar dentro da cota gratuita do Google (5.000 buscas/mês).
const LIMITE_DIA = 150;
const LIMITE_MES = 4000;

// Retorna true (liberado), false (limite atingido) ou null (erro no contador).
async function reservarBusca(): Promise<boolean | null> {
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
      p_tipo: 'busca',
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
    const texto = String(corpo.consulta ?? '').trim().slice(0, 100);

    if (texto.length < 2) {
      return new Response(JSON.stringify({ lugares: [] }), {
        headers: JSON_HEADERS,
      });
    }

    // Reserva uma "ficha" ANTES de chamar o Google.
    const liberado = await reservarBusca();
    if (liberado === null) {
      // Se o contador falhar, bloqueia por segurança (nunca gasta sem controle).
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
      'https://places.googleapis.com/v1/places:searchText',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': Deno.env.get('GOOGLE_PLACES_API_KEY') ?? '',
          'X-Goog-FieldMask':
            'places.id,places.displayName,places.formattedAddress,' +
            'places.primaryType,places.location,places.accessibilityOptions',
        },
        body: JSON.stringify({
          textQuery: texto,
          languageCode: 'pt-BR',
          regionCode: 'BR',
          maxResultCount: 10,
          locationBias: {
            circle: {
              center: { latitude: -19.9167, longitude: -43.9345 },
              radius: 30000,
            },
          },
        }),
      },
    );

    if (!resposta.ok) {
      const detalhe = await resposta.text();
      return new Response(
        JSON.stringify({ erro: 'Falha na busca', detalhe }),
        { status: 502, headers: JSON_HEADERS },
      );
    }

    const dados = await resposta.json();
    // deno-lint-ignore no-explicit-any
    const lugares = (dados.places ?? []).map((p: any) => ({
      id: p.id,
      nome: p.displayName?.text ?? '',
      endereco: p.formattedAddress ?? '',
      tipo: p.primaryType ?? '',
      lat: p.location?.latitude ?? null,
      lng: p.location?.longitude ?? null,
      acessibilidade: p.accessibilityOptions ?? null,
    }));

    return new Response(JSON.stringify({ lugares }), {
      headers: JSON_HEADERS,
    });
  } catch (e) {
    return new Response(JSON.stringify({ erro: String(e) }), {
      status: 500,
      headers: JSON_HEADERS,
    });
  }
});
