alter table public.product_costs enable row level security;

drop policy if exists "Admins can view product costs" on public.product_costs;

create policy "Admins can view product costs" on public.product_costs for
select
  to authenticated using (public.is_admin ());

revoke all on table public.product_costs
from
  public,
  anon,
  authenticated;

grant
select
  on table public.product_costs to authenticated;
