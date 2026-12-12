import { resolveErrorMessage } from '@/utils/appErrors'

const UNIQUE_VIOLATION = '23505'
const INSUFFICIENT_PRIVILEGE = '42501'
const NO_ROWS_RETURNED = 'PGRST116'

export function getProductErrorMessage(
  error,
  fallback = 'Ocurrió un error al procesar el producto',
) {
  if (error?.code === UNIQUE_VIOLATION) {
    const detail = error.detail || error.message || ''

    if (detail.includes('products_variant_group_color_size_uq')) {
      return 'Ya existe una variante con ese color y talla'
    }

    return 'Ya existe un producto idéntico y activo'
  }

  return resolveErrorMessage(error, {
    codeMessages: {
      [INSUFFICIENT_PRIVILEGE]: 'No tienes permisos para realizar esta acción',
      [NO_ROWS_RETURNED]:
        'No se pudo completar la acción. Verifica tus permisos o que el producto aún exista',
    },
    fallback,
  })
}
