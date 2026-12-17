-- Esquema do banco como estava antes das migrações seguintes.
-- Reconstruído a partir do projeto no Supabase em 17/12/2026.

-- Avaliações feitas pela comunidade ------------------------------------------
create table public.avaliacoes (
  id uuid primary key default gen_random_uuid(),
  local_id text not null,
  nome text check (nome is null or char_length(nome) <= 80),
  comentario text not null default '' check (char_length(comentario) <= 1000),
  respostas jsonb not null default '{}'::jsonb,
  criado_em timestamptz not null default now(),
  dispositivo_hash text not null,
  oculta boolean not null default false,
  constraint avaliacoes_um_por_dispositivo unique (local_id, dispositivo_hash)
);
create index avaliacoes_local_id_criado_em_idx
  on public.avaliacoes (local_id, criado_em desc);

alter table public.avaliacoes enable row level security;
create policy "Leitura publica das avaliacoes" on public.avaliacoes
  for select to anon, authenticated using (true);

-- Telefone de quem avaliou: privado, sem nenhuma política de leitura ----------
create table public.contatos_avaliacao (
  avaliacao_id uuid primary key
    references public.avaliacoes (id) on delete cascade,
  telefone text not null check (char_length(telefone) <= 30),
  criado_em timestamptz not null default now()
);
alter table public.contatos_avaliacao enable row level security;

-- Denúncias ------------------------------------------------------------------
create table public.denuncias (
  id uuid primary key default gen_random_uuid(),
  avaliacao_id text not null,
  dispositivo_hash text not null,
  motivo text not null,
  criado_em timestamptz not null default now(),
  unique (avaliacao_id, dispositivo_hash)
);
alter table public.denuncias enable row level security;

-- Contador de uso da API do Google -------------------------------------------
create table public.uso_google (
  periodo text not null,
  tipo text not null,
  total integer not null default 0,
  primary key (periodo, tipo)
);
alter table public.uso_google enable row level security;

-- Permissões das tabelas (o app só lê avaliações) ----------------------------
revoke all on public.avaliacoes, public.contatos_avaliacao,
  public.denuncias, public.uso_google from anon, authenticated;
grant select on public.avaliacoes to anon, authenticated;

-- Funções --------------------------------------------------------------------
create or replace function public.reservar_uso_google(
  p_tipo text, p_limite_dia integer, p_limite_mes integer)
returns boolean
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_agora timestamp := now() at time zone 'America/Sao_Paulo';
  v_dia text := to_char(v_agora, 'YYYY-MM-DD');
  v_mes text := to_char(v_agora, 'YYYY-MM');
  v_total_dia integer;
  v_total_mes integer;
begin
  insert into public.uso_google (periodo, tipo, total)
  values (v_dia, p_tipo, 0), (v_mes, p_tipo, 0)
  on conflict do nothing;

  select total into v_total_dia from public.uso_google
   where periodo = v_dia and tipo = p_tipo for update;
  select total into v_total_mes from public.uso_google
   where periodo = v_mes and tipo = p_tipo for update;

  if v_total_dia >= p_limite_dia or v_total_mes >= p_limite_mes then
    return false;
  end if;

  update public.uso_google
     set total = total + 1
   where tipo = p_tipo and periodo in (v_dia, v_mes);

  return true;
end;
$function$;

create or replace function public.enviar_avaliacao(
  p_local_id text, p_nome text, p_comentario text, p_respostas jsonb,
  p_contato text, p_dispositivo text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_hash text;
  v_id uuid;
begin
  if p_local_id is null or char_length(p_local_id) > 200 then
    raise exception 'local_invalido';
  end if;
  if p_dispositivo is null
     or char_length(p_dispositivo) < 16
     or char_length(p_dispositivo) > 100 then
    raise exception 'dispositivo_invalido';
  end if;

  v_hash := encode(sha256(convert_to(p_dispositivo, 'utf8')), 'hex');

  insert into public.avaliacoes
    (local_id, nome, comentario, respostas, dispositivo_hash)
  values (
    p_local_id,
    nullif(trim(p_nome), ''),
    coalesce(p_comentario, ''),
    coalesce(p_respostas, '{}'::jsonb),
    v_hash
  )
  on conflict (local_id, dispositivo_hash) do update
    set nome = excluded.nome,
        comentario = excluded.comentario,
        respostas = excluded.respostas,
        criado_em = now()
  returning id into v_id;

  if p_contato is not null and trim(p_contato) <> '' then
    insert into public.contatos_avaliacao (avaliacao_id, telefone)
    values (v_id, trim(p_contato))
    on conflict (avaliacao_id) do update set telefone = excluded.telefone;
  end if;
end;
$function$;

create or replace function public.denunciar_avaliacao(
  p_avaliacao text, p_dispositivo text, p_motivo text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_hash text;
  v_total int;
begin
  if p_motivo not in ('ofensivo', 'spam', 'falso') then
    raise exception 'motivo invalido';
  end if;

  if not exists (select 1 from public.avaliacoes where id::text = p_avaliacao) then
    raise exception 'avaliacao nao encontrada';
  end if;

  v_hash := encode(sha256(convert_to(p_dispositivo, 'utf8')), 'hex');

  insert into public.denuncias (avaliacao_id, dispositivo_hash, motivo)
  values (p_avaliacao, v_hash, p_motivo)
  on conflict (avaliacao_id, dispositivo_hash) do nothing;

  select count(*) into v_total
  from public.denuncias
  where avaliacao_id = p_avaliacao;

  -- 3 dispositivos diferentes denunciaram: oculta até você revisar
  if v_total >= 3 then
    update public.avaliacoes set oculta = true where id::text = p_avaliacao;
  end if;
end;
$function$;

-- Só o servidor (funções do Supabase) pode usar o contador do Google.
revoke execute on function public.reservar_uso_google(text, integer, integer)
  from public, anon, authenticated;
