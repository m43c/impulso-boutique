import { resolveErrorMessage } from '@/utils/appErrors'

const UNIQUE_VIOLATION = '23505'
const INSUFFICIENT_PRIVILEGE = '42501'
const NO_ROWS_RETURNED = 'PGRST116'

export function getSupplierErrorMessage(
  error,
  fallback = 'Ocurrió un error al procesar el proveedor',
) {
  return resolveErrorMessage(error, {
    codeMessages: {
      [UNIQUE_VIOLATION]: 'Ya existe un proveedor activo con ese nombre',
      [INSUFFICIENT_PRIVILEGE]: 'No tienes permisos para realizar esta acción',
      [NO_ROWS_RETURNED]:
        'No se pudo completar la acción. Verifica tus permisos o que el proveedor aún exista',
    },
    fallback,
  })
}
