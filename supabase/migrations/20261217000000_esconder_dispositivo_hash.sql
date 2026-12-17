-- O código do celular (dispositivo_hash) só serve para limitar uma avaliação
-- por local. Se qualquer pessoa puder lê-lo, dá para saber que várias
-- avaliações "anônimas" vieram do mesmo celular.
-- Aqui a leitura pública passa a valer só para as colunas que o app usa.
-- As funções enviar_avaliacao e denunciar_avaliacao continuam funcionando,
-- porque rodam com permissão do dono (security definer).
revoke select on public.avaliacoes from anon, authenticated;
grant select (id, local_id, nome, comentario, respostas, criado_em, oculta)
  on public.avaliacoes to anon, authenticated;
