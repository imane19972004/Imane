const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { surah, ayah, translationId } = await req.json()

    const params = new URLSearchParams({
      words: 'false',
      translations: String(translationId ?? 136),
      fields: 'text_uthmani,verse_key',
    })

    const response = await fetch(
      `https://api.quran.com/api/v4/verses/by_key/${surah}:${ayah}?${params}`
    )

    const data = await response.json()

    if (!response.ok) {
      throw new Error(data?.error ?? 'Quran API error')
    }

    return new Response(JSON.stringify(data), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  }
})
