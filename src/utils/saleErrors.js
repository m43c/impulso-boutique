import { resolveErrorMessage } from '@/utils/appErrors'

const INSUFFICIENT_PRIVILEGE = '42501'
const DUPLICATE_UNIT = '23505'

const UNIT_STATUS_MESSAGES = {
  sold: 'La unidad ya fue vendida',
  returned: 'La unidad fue devuelta',
  unavailable: 'La unidad no está disponible',
}

const STATUS_REPLACEMENTS = {
  sold: 'vendida',
  returned: 'devuelta',
  unavailable: 'no disponible',
  available: 'disponible',
}

export const SALE_MAX_UNITS = 50

export function getUnitAvailabilityMessage(status) {
  return UNIT_STATUS_MESSAGES[status] ?? 'La unidad no está disponible'
}

function translateStatuses(message) {
  return message.replace(
    /\b(sold|returned|unavailable|available)\b/gi,
    (match) => STATUS_REPLACEMENTS[match.toLowerCase()] ?? match,
  )
}

export function getSaleErrorMessage(
  error,
  fallback = 'No se pudo completar la venta. Inténtalo nuevamente',
) {
  const message = resolveErrorMessage(error, {
    codeMessages: {
      [INSUFFICIENT_PRIVILEGE]: 'No tienes permisos para realizar esta acción',
      [DUPLICATE_UNIT]: 'No se puede vender la misma unidad dos veces en una venta',
    },
    fallback,
  })

  return translateStatuses(message)
}
