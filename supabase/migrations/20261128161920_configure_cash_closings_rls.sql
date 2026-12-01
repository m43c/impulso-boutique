alter table public.cash_closings enable row level security;

create policy "Admins can view cash closings" on public.cash_closings for
select
  to authenticated using (public.is_admin ());
