-- As respostas das avaliações passam a ser salvas pelo código fixo do item
-- (ex.: "banheiro") em vez do nome que aparece na tela. Assim dá para mudar o
-- texto de um item sem perder as avaliações antigas.
-- Os códigos ficam em lib/models/local.dart (itensAcessibilidade).
with mapa(nome, codigo) as (
  values
    ('Entrada sem degraus ou com rampa', 'entrada'),
    ('Vaga de estacionamento reservada', 'estacionamento'),
    ('Banheiro adaptado', 'banheiro'),
    ('Assentos acessíveis para cadeira de rodas', 'assentos'),
    ('Piso tátil', 'piso_tatil'),
    ('Cardápio ou informações em formato acessível', 'informacao_acessivel'),
    ('Aceita cão-guia', 'cao_guia'),
    ('Atendimento em Libras', 'libras'),
    ('Atendimento por escrito ou informações visuais, não só por voz',
      'atendimento_escrito'),
    ('Equipe preparada para atender pessoas com deficiência',
      'equipe_preparada'),
    ('Sinalização clara e linguagem simples', 'sinalizacao_clara'),
    ('Ambiente com pouco ruído', 'pouco_ruido'),
    ('Espaço calmo ou horário mais tranquilo', 'espaco_calmo')
)
update public.avaliacoes a
   set respostas = (
     select coalesce(jsonb_object_agg(coalesce(m.codigo, r.key), r.value), '{}')
       from jsonb_each(a.respostas) r
       left join mapa m on m.nome = r.key
   )
 where exists (
   select 1 from jsonb_object_keys(a.respostas) k join mapa m on m.nome = k
 );

-- Havia duas políticas iguais de leitura pública; fica só uma.
drop policy if exists "Permitir leitura pública das avaliações"
  on public.avaliacoes;
