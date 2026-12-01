create or replace function public.get_cash_moves_facets (
  p_search text default null,
  p_from timestamptz default null,
  p_to timestamptz default null,
  p_types text[] default null,
  p_profile_ids uuid[] default null
) returns jsonb language plpgsql security definer
set
  search_path = public as $$
declare
  v_search text;
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar el historial de caja'
      using errcode = '42501';
  end if;

  v_search := lower(extensions.unaccent (btrim (coalesce(p_search, ''))));

  return (
    with base as (
      select
        m.type,
        m.profile_id,
        coalesce(pr.full_name, '—') as profile_name
      from public.cash_moves m
      left join public.profiles pr on pr.id = m.profile_id
      where (p_from is null or m.created_at >= p_from)
        and (p_to is null or m.created_at < p_to)
        and (
          v_search = ''
          or position(v_search in lower(extensions.unaccent (btrim (m.note)))) > 0
          or position(v_search in lower(extensions.unaccent (btrim (coalesce(pr.full_name, ''))))) > 0
        )
    )
    select jsonb_build_object(
      'type', coalesce((
        select jsonb_agg(
          jsonb_build_object('value', value, 'label', label, 'count', uses)
          order by uses desc, label, value
        )
        from (
          select
            type::text as value,
            case type
              when 'deposit' then 'Ingreso'
              else 'Retiro'
            end as label,
            count(*) as uses
          from base
          where (
            p_profile_ids is null
            or cardinality(p_profile_ids) = 0
            or profile_id = any(p_profile_ids)
          )
          group by type
        ) type_options
      ), '[]'::jsonb),
      'profile', coalesce((
        select jsonb_agg(
          jsonb_build_object('value', value, 'label', label, 'count', uses)
          order by uses desc, label, value
        )
        from (
          select
            profile_id as value,
            profile_name as label,
            count(*) as uses
          from base
          where (
            p_types is null
            or cardinality(p_types) = 0
            or type::text = any(p_types)
          )
          group by profile_id, profile_name
        ) profile_options
      ), '[]'::jsonb)
    )
  );
end;
$$;

revoke all on function public.get_cash_moves_facets (text, timestamptz, timestamptz, text[], uuid[])
from
  public,
  anon;

grant
execute on function public.get_cash_moves_facets (text, timestamptz, timestamptz, text[], uuid[]) to authenticated;
