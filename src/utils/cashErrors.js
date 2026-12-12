import { resolveErrorMessage } from '@/utils/appErrors'

const INSUFFICIENT_PRIVILEGE = '42501'
const UNIQUE_VIOLATION = '23505'
const INVALID_TEXT_REPRESENTATION = '22P02'

const CASH_CODE_MESSAGES = {
  S8001: 'No hay actividad desde el último cierre',
  S8002: 'El efectivo esperado cambió. Revisa el monto antes de cerrar',
  S8003: 'El retiro supera el efectivo esperado',
  S8004: 'La diferencia requiere una nota',
  [INSUFFICIENT_PRIVILEGE]: 'No tienes permisos para realizar esta acción',
  [UNIQUE_VIOLATION]: 'Ya existe un registro con esos datos',
  [INVALID_TEXT_REPRESENTATION]: 'El tipo de movimiento no es válido',
}

export function getCashErrorMessage(
  error,
  fallback = 'No se pudo completar la operación. Inténtalo nuevamente',
) {
  return resolveErrorMessage(error, {
    codeMessages: CASH_CODE_MESSAGES,
    fallback,
    domainCodes: ['23514'],
  })
}

export function getCashExpectedFromError(error) {
  const details = error?.details

  if (typeof details !== 'string' || details.trim().length === 0) {
    return null
  }

  const value = Number(details)

  return Number.isFinite(value) ? value : null
}
