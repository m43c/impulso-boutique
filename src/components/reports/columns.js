import { formatCount } from '@/utils/analytics'
import { formatCurrency } from '@/utils/currency'
import { formatDateTimeLaPaz } from '@/utils/date'
import {
  formatReportMargin,
  formatReportReturnRate,
  formatReportTurnover,
  getInventoryStatusMeta,
} from '@/utils/reports'
import { formatPaymentMethod, formatSaleAmount } from '@/utils/sales'

const PAYMENT_STYLES = {
  cash: 'border-emerald-500/30 bg-emerald-500/10 text-emerald-400',
  qr_transfer: 'border-sky-500/30 bg-sky-500/10 text-sky-400',
  cambio: 'border-amber-500/30 bg-amber-500/10 text-amber-400',
}

export function getReportPaymentStyle(method) {
  return PAYMENT_STYLES[method ?? 'cambio'] ?? ''
}

export const salesCsvColumns = [
  {
    key: 'created_at',
    header: 'Fecha',
    format: (value) => formatDateTimeLaPaz(value),
  },
  { key: 'seller_name', header: 'Cajero' },
  {
    key: 'payment_method',
    header: 'Método',
    format: (value) => formatPaymentMethod(value),
  },
  { key: 'total_amount', header: 'Total', numeric: true },
  { key: 'refunded_amount', header: 'Reembolsado', numeric: true },
  { key: 'net_amount', header: 'Neto', numeric: true },
]

export const inventoryReportColumns = [
  { key: 'product_name', header: 'Producto' },
  { key: 'category', header: 'Categoría' },
  {
    key: 'stock',
    header: 'Stock',
    align: 'right',
    format: (value) => formatCount(value),
  },
  {
    key: 'retail_value',
    header: 'Valor venta',
    align: 'right',
    format: (value) => formatCurrency(value ?? 0),
  },
  {
    key: 'cost_value',
    header: 'Valor costo',
    align: 'right',
    format: (value) => (value === null || value === undefined ? '—' : formatCurrency(value)),
  },
  { key: 'status', header: 'Estado' },
  {
    key: 'units_sold',
    header: 'Vendidas',
    align: 'right',
    format: (value) => formatCount(value),
  },
  {
    key: 'turnover_rate',
    header: 'Rotación aprox.',
    align: 'right',
    format: (value) => formatReportTurnover(value),
  },
]

export const inventoryCsvColumns = [
  { key: 'product_name', header: 'Producto' },
  { key: 'category', header: 'Categoría' },
  { key: 'stock', header: 'Stock', numeric: true },
  { key: 'retail_value', header: 'Valor venta', numeric: true },
  { key: 'cost_value', header: 'Valor costo', numeric: true },
  {
    key: 'status',
    header: 'Estado',
    format: (value) => getInventoryStatusMeta(value).label,
  },
  { key: 'units_sold', header: 'Vendidas', numeric: true },
  { key: 'turnover_rate', header: 'Rotación aprox.', numeric: true },
]

export const productsReportColumns = [
  { key: 'product_name', header: 'Producto' },
  { key: 'category', header: 'Categoría' },
  {
    key: 'units_sold',
    header: 'Unidades',
    align: 'right',
    defaultDirection: 'desc',
    format: (value) => formatCount(value),
  },
  {
    key: 'sales_amount',
    header: 'Venta',
    align: 'right',
    format: (value) => formatSaleAmount(value ?? 0),
  },
  {
    key: 'units_returned',
    header: 'Devueltas',
    align: 'right',
    format: (value) => formatCount(value),
  },
  {
    key: 'return_rate',
    header: 'Tasa devolución',
    align: 'right',
    format: (value) => formatReportReturnRate(value),
  },
  {
    key: 'estimated_margin',
    header: 'Margen estimado',
    align: 'right',
    format: (value) => formatReportMargin(value),
  },
]

export const productsCsvColumns = [
  { key: 'product_name', header: 'Producto' },
  { key: 'category', header: 'Categoría' },
  { key: 'units_sold', header: 'Unidades', numeric: true },
  { key: 'sales_amount', header: 'Venta', numeric: true },
  { key: 'units_returned', header: 'Devueltas', numeric: true },
  { key: 'return_rate', header: 'Tasa devolución', numeric: true },
  { key: 'estimated_margin', header: 'Margen', numeric: true },
]

export const sellersReportColumns = [
  { key: 'seller_name', header: 'Vendedor' },
  {
    key: 'sales_count',
    header: 'Ventas',
    align: 'right',
    format: (value) => formatCount(value),
  },
  {
    key: 'sales_amount',
    header: 'Monto',
    align: 'right',
    format: (value) => formatSaleAmount(value ?? 0),
  },
  {
    key: 'avg_sale_amount',
    header: 'Venta promedio',
    align: 'right',
    format: (value) => formatSaleAmount(value ?? 0),
  },
]

export const sellersCsvColumns = [
  { key: 'seller_name', header: 'Vendedor' },
  { key: 'sales_count', header: 'Ventas', numeric: true },
  { key: 'sales_amount', header: 'Monto', numeric: true },
  { key: 'avg_sale_amount', header: 'Venta promedio', numeric: true },
]
