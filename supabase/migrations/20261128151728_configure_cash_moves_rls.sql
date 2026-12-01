alter table public.cash_moves enable row level security;

create policy "Admins can view cash moves" on public.cash_moves for
select
  to authenticated using (public.is_admin ());
