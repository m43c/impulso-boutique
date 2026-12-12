import { resolveErrorMessage } from '@/utils/appErrors'
import { formatPaymentMethod } from '@/utils/sales'

export const DASHBOARD_PERIOD_OPTIONS = [
  { value: 1, label: 'Hoy' },
  { value: 7, label: '7 días' },
  { value: 30, label: '30 días' },
]

export const DASHBOARD_RANGE_OPTIONS = [
  { value: 7, label: '7 días' },
  { value: 30, label: '30 días' },
]

export const PAYMENT_METHOD_META = {
  cash: { label: 'Efectivo', color: 'var(--chart-1)' },
  qr_transfer: { label: 'QR', color: 'var(--chart-2)' },
}

export function getPaymentMethodMeta(method) {
  return (
    PAYMENT_METHOD_META[method] ?? {
      label: formatPaymentMethod(method),
      color: 'var(--chart-3)',
    }
  )
}

export function formatCount(value) {
  const count = Number(value ?? 0)

  if (!Number.isFinite(count)) {
    return '0'
  }

  return count.toLocaleString('es-BO')
}

export function formatTurnover(value) {
  const number = Number(value)

  if (!Number.isFinite(number)) {
    return '—'
  }

  return number.toLocaleString('es-BO', {
    minimumFractionDigits: 1,
    maximumFractionDigits: 2,
  })
}

export function formatCompactCurrency(value) {
  const number = Number(value ?? 0)

  if (!Number.isFinite(number)) {
    return '—'
  }

  return `Bs. ${number.toLocaleString('es-BO', {
    notation: 'compact',
    maximumFractionDigits: 1,
  })}`
}

export function formatPercent(value) {
  const number = Number(value ?? 0)

  if (!Number.isFinite(number)) {
    return '0 %'
  }

  return `${number.toLocaleString('es-BO', { maximumFractionDigits: 1 })} %`
}

export function formatCoverageDays(value) {
  const days = Number(value)

  if (value === null || value === undefined || !Number.isFinite(days)) {
    return '—'
  }

  return `${formatCount(days)} d`
}

export function formatDaysSinceLastSale(value) {
  if (value === null || value === undefined) {
    return 'Sin venta'
  }

  const days = Number(value)

  if (!Number.isFinite(days) || days < 0) {
    return 'Sin venta'
  }

  if (days === 0) {
    return 'Hoy'
  }

  return `${formatCount(days)} d`
}

export function formatDayLabel(value) {
  if (!value) {
    return ''
  }

  const match = String(value).match(/^(\d{4})-(\d{2})-(\d{2})/)

  if (match) {
    return `${match[3]}/${match[2]}`
  }

  const date = value instanceof Date ? value : new Date(value)

  if (Number.isNaN(date.getTime())) {
    return String(value)
  }

  return date.toLocaleDateString('es-BO', {
    day: '2-digit',
    month: '2-digit',
  })
}

export function buildSalesByDaySeries(rows = []) {
  return rows.map((row, index) => ({
    index,
    day: row.sale_day,
    label: formatDayLabel(row.sale_day),
    amount: Number(row.sales_amount ?? 0),
    count: Number(row.sales_count ?? 0),
  }))
}

export function buildSalesByMethodSeries(rows = []) {
  const total = rows.reduce((sum, row) => sum + Number(row.sales_amount ?? 0), 0)

  return rows.map((row) => {
    const amount = Number(row.sales_amount ?? 0)
    const meta = getPaymentMethodMeta(row.payment_method)

    return {
      method: row.payment_method,
      label: meta.label,
      color: meta.color,
      amount,
      count: Number(row.sales_count ?? 0),
      percent: total > 0 ? (amount / total) * 100 : 0,
    }
  })
}

export function getAnalyticsErrorMessage(error, fallback = 'No se pudo cargar la información') {
  return resolveErrorMessage(error, {
    codeMessages: {
      42501: 'No tienes permisos para ver esta información',
    },
    fallback,
  })
}
