const INSUFFICIENT_PRIVILEGE = '42501'
const CHECK_VIOLATION = '23514'
const UNIQUE_VIOLATION = '23505'
const INVALID_TEXT_REPRESENTATION = '22P02'

const CASH_CODE_MESSAGES = {
  S8001: 'No hay actividad desde el último cierre',
  S8002: 'El efectivo esperado cambió. Revisa el monto antes de cerrar',
  S8003: 'El retiro supera el efectivo esperado',
  S8004: 'La diferencia requiere una nota',
}

export function getCashErrorMessage(
  error,
  fallback = 'No se pudo completar la operación. Inténtalo nuevamente',
) {
  if (!error) {
    return fallback
  }

  if (error.code === INSUFFICIENT_PRIVILEGE) {
    return 'No tienes permisos para realizar esta acción'
  }

  if (CASH_CODE_MESSAGES[error.code]) {
    return CASH_CODE_MESSAGES[error.code]
  }

  if (error.code === UNIQUE_VIOLATION) {
    return 'Ya existe un registro con esos datos'
  }

  if (error.code === INVALID_TEXT_REPRESENTATION) {
    return 'El tipo de movimiento no es válido'
  }

  if (typeof error.message === 'string' && error.message.trim().length > 0) {
    return error.message.trim()
  }

  if (error.code === CHECK_VIOLATION) {
    return 'Revisa los datos ingresados'
  }

  return fallback
}

export function getCashExpectedFromError(error) {
  const details = error?.details

  if (typeof details !== 'string' || details.trim().length === 0) {
    return null
  }

  const value = Number(details)

  return Number.isFinite(value) ? value : null
}
