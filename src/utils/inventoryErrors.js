import { resolveErrorMessage } from '@/utils/appErrors'

const INSUFFICIENT_PRIVILEGE = '42501'
const UNIQUE_VIOLATION = '23505'
const NO_ROWS_RETURNED = 'PGRST116'

const STATUS_LABELS = {
  sold: 'vendida',
  returned: 'devuelta',
  unavailable: 'no disponible',
  available: 'disponible',
}

function translateStatuses(message) {
  return message.replace(
    /\b(sold|returned|unavailable|available)\b/gi,
    (match) => STATUS_LABELS[match.toLowerCase()] ?? match,
  )
}

function resolveError(error, fallback) {
  return translateStatuses(
    resolveErrorMessage(error, {
      codeMessages: {
        [INSUFFICIENT_PRIVILEGE]: 'No tienes permisos para realizar esta acción',
        [UNIQUE_VIOLATION]: 'Ya existe un registro con esos datos',
        [NO_ROWS_RETURNED]:
          'No se pudo completar la acción. Actualiza la lista e inténtalo de nuevo',
      },
      fallback,
    }),
  )
}

export function getRegisterEntryErrorMessage(
  error,
  fallback = 'No se pudieron registrar las unidades. Inténtalo nuevamente',
) {
  return resolveError(error, fallback)
}

export function getRegisterExitErrorMessage(
  error,
  fallback = 'No se pudo registrar la salida. Inténtalo nuevamente',
) {
  return resolveError(error, fallback)
}

export function getReactivateUnitErrorMessage(
  error,
  fallback = 'No se pudo reactivar la unidad. Inténtalo nuevamente',
) {
  return resolveError(error, fallback)
}

export function getRegisterCountErrorMessage(
  error,
  fallback = 'No se pudo registrar el conteo. Inténtalo nuevamente',
) {
  return resolveError(error, fallback)
}
