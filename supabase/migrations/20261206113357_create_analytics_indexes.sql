create index if not exists idx_sales_profile_id_created_at on public.sales (profile_id, created_at);

create index if not exists idx_sale_details_product_unit_id on public.sale_details (product_unit_id);

create index if not exists idx_product_units_product_id_status on public.product_units (product_id, status);

create index if not exists idx_product_units_status on public.product_units (status);

create index if not exists idx_inventory_moves_product_unit_id_created_at on public.inventory_moves (product_unit_id, created_at);
