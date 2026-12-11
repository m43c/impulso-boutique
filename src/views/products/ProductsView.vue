<script setup>
import { computed, onMounted, onBeforeUnmount, ref } from 'vue'
import { useRouter } from 'vue-router'
import { useProductsStore } from '@/stores/products'
import { useSuppliersStore } from '@/stores/suppliers'
import { useMediaQuery } from '@vueuse/core'
import { PackagePlus } from '@lucide/vue'
import { toast } from 'vue-sonner'
import { Button } from '@/components/ui/button'
import {
  Sheet,
  SheetContent,
  SheetDescription,
  SheetHeader,
  SheetTitle,
} from '@/components/ui/sheet'
import {
  Drawer,
  DrawerContent,
  DrawerDescription,
  DrawerHeader,
  DrawerTitle,
} from '@/components/ui/drawer'
import ProductForm from '@/components/products/ProductForm.vue'
import ProductsList from '@/components/products/ProductsList.vue'
import { getProductErrorMessage } from '@/utils/productErrors'
import { usePermissions } from '@/composables/usePermissions'

const router = useRouter()
const productsStore = useProductsStore()
const suppliersStore = useSuppliersStore()

const isDesktop = useMediaQuery('(min-width: 768px)')
const { can } = usePermissions()

const isSheetOpen = ref(false)
const fetchError = ref(null)
const formError = ref(null)
const formMode = ref('create')
const formProduct = ref(null)

const formTitle = computed(() => {
  if (formMode.value === 'edit') {
    return 'Editar producto'
  }

  if (formMode.value === 'variant') {
    return 'Crear variante'
  }

  return 'Agregar producto'
})

const formDescription = computed(() => {
  if (formMode.value === 'edit') {
    return 'Actualiza la información del producto'
  }

  if (formMode.value === 'variant') {
    return 'Crea una nueva variante modificando los atributos que necesites'
  }

  return 'Completa la información del nuevo producto'
})

async function loadProducts() {
  fetchError.value = null
  try {
    await productsStore.fetchProducts()
  } catch (error) {
    console.error('Error al cargar productos:', error)
    fetchError.value = 'No se pudieron cargar los productos'
  }
}

function loadOptions() {
  productsStore.fetchOptions().catch((error) => {
    console.error('Error al cargar las sugerencias:', error)
  })

  suppliersStore.fetchSuppliers().catch((error) => {
    console.error('Error al cargar los proveedores:', error)
  })
}

const isScrollingDown = ref(false)
let lastScrollY = 0

function handleScroll() {
  const currentScrollY = window.scrollY

  if (currentScrollY <= 0) {
    isScrollingDown.value = false
    lastScrollY = currentScrollY
    return
  }

  const diff = currentScrollY - lastScrollY

  if (diff > 10) {
    isScrollingDown.value = true
  } else if (diff < -10) {
    isScrollingDown.value = false
  }

  if (Math.abs(diff) > 2) {
    lastScrollY = currentScrollY
  }
}

onMounted(() => {
  loadProducts()
  window.addEventListener('scroll', handleScroll, { passive: true })
})

onBeforeUnmount(() => {
  window.removeEventListener('scroll', handleScroll)
})

async function handleSubmit(formData) {
  const mode = formMode.value
  formError.value = null
  let productId = null
  let successMessage = ''
  let successOptions = undefined

  try {
    const payload = {
      name: formData.name,
      description: formData.description,
      category: formData.category,
      brand: formData.brand,
      color: formData.color,
      size: formData.size,
      price: formData.price,
      min_stock: formData.minStock,
      supplier_id: formData.supplierId || null,
      is_active: formData.isActive,
    }

    if (mode === 'edit') {
      productId = formProduct.value.id
      await productsStore.updateProduct({ ...payload, id: productId }, formData.image)
      successMessage = 'Producto actualizado correctamente'
    } else if (mode === 'variant') {
      const imagePublicId = formData.image ? null : (formProduct.value?.image_public_id ?? null)

      productId = await productsStore.createProductVariant(
        formProduct.value.id,
        payload,
        formData.image,
        imagePublicId,
      )

      successMessage = 'Variante creada'
      successOptions = {
        action: { label: 'Ver producto', onClick: () => router.push('/products/' + productId) },
      }
    } else {
      const createdProduct = await productsStore.createProduct(payload, formData.image)
      productId = createdProduct?.id ?? null
      successMessage = 'Producto creado correctamente'
    }
  } catch (error) {
    console.error('Error al guardar el producto:', error)
    formError.value = getProductErrorMessage(
      error,
      mode === 'edit'
        ? 'No se pudo actualizar el producto'
        : mode === 'variant'
          ? 'No se pudo crear la variante'
          : 'No se pudo crear el producto',
    )
    return
  }

  let costError = null

  if (can('products:view-cost') && productId) {
    const shouldSaveCost =
      mode === 'edit' || (formData.cost !== null && formData.cost !== undefined)

    if (shouldSaveCost) {
      try {
        await productsStore.saveProductCost(productId, formData.cost ?? null)
      } catch (error) {
        console.error('Error al guardar el costo del producto:', error)
        costError = error
      }
    }
  }

  if (costError) {
    toast.warning(
      getProductErrorMessage(costError, 'Producto guardado, pero no se pudo guardar el costo'),
      successOptions,
    )
  } else if (successMessage) {
    toast.success(successMessage, successOptions)
  }

  loadProducts()

  isSheetOpen.value = false
  formMode.value = 'create'
  formProduct.value = null
}

function handleCancel() {
  isSheetOpen.value = false
  formMode.value = 'create'
  formProduct.value = null
  formError.value = null
}

function handleAddProduct() {
  formMode.value = 'create'
  formProduct.value = null
  formError.value = null
  isSheetOpen.value = true

  loadOptions()
}

function handleEditProduct(product) {
  formMode.value = 'edit'
  formProduct.value = product
  formError.value = null
  isSheetOpen.value = true

  loadOptions()
}

function handleCreateProductVariant(product) {
  formMode.value = 'variant'
  formProduct.value = product
  formError.value = null
  isSheetOpen.value = true

  loadOptions()
}

async function handleToggleStatus(product) {
  const isDeactivating = product.is_active
  const actionText = isDeactivating ? 'desactivar' : 'activar'

  try {
    await productsStore.toggleProductStatus(product.id, !isDeactivating)
    toast.success(`Producto ${isDeactivating ? 'desactivado' : 'activado'} correctamente`)
    loadProducts()
  } catch (error) {
    console.error(`Error al ${actionText} producto:`, error)
    toast.error(getProductErrorMessage(error, `No se pudo ${actionText} el producto`))
  }
}
</script>

<template>
  <div class="flex min-h-0 flex-1 flex-col gap-4 px-6">
    <!-- Products list -->
    <ProductsList
      :products="productsStore.products"
      :is-loading="productsStore.isFetching"
      :error="fetchError"
      @add-product="handleAddProduct"
      @edit-product="handleEditProduct"
      @create-variant="handleCreateProductVariant"
      @toggle-status="handleToggleStatus"
      @retry="loadProducts"
      @refresh="loadProducts"
    />
    <!-- Floating add product button -->
    <Button
      v-if="!fetchError && can('products:create')"
      size="icon"
      :class="[
        'fixed right-4 bottom-4 z-50 h-12 w-12 rounded-full shadow-lg transition-all duration-300 md:hidden',
        isScrollingDown
          ? 'pointer-events-none translate-y-4 opacity-0'
          : 'translate-y-0 opacity-100',
      ]"
      aria-label="Agregar producto"
      :disabled="productsStore.isFetching"
      @click="handleAddProduct"
    >
      <PackagePlus class="size-5" />
    </Button>
    <!-- Desktop view -->
    <Sheet v-if="isDesktop" v-model:open="isSheetOpen">
      <SheetContent
        v-if="can('products:create') || can('products:update')"
        side="right"
        class="w-full px-5 py-4 sm:max-w-md"
      >
        <SheetHeader class="gap-0.5 p-0 pb-0">
          <SheetTitle class="lg:text-[13px]">{{ formTitle }}</SheetTitle>
          <SheetDescription class="lg:text-xs">{{ formDescription }}</SheetDescription>
        </SheetHeader>
        <ProductForm
          :product="formProduct"
          :mode="formMode"
          :is-loading="
            productsStore.isCreating || productsStore.isUpdating || productsStore.isSavingCost
          "
          :error-message="formError"
          :options="productsStore.options"
          :suppliers="suppliersStore.suppliers"
          @submit="handleSubmit"
          @cancel="handleCancel"
        />
      </SheetContent>
    </Sheet>
    <!-- Mobile view -->
    <Drawer v-else v-model:open="isSheetOpen">
      <DrawerContent
        v-if="can('products:create') || can('products:update')"
        class="flex h-[90dvh] flex-col pb-1"
      >
        <DrawerHeader class="px-5 pt-3 pb-2 text-left gap-0">
          <DrawerTitle class="text-[13px]">{{ formTitle }}</DrawerTitle>
          <DrawerDescription class="text-xs">{{ formDescription }}</DrawerDescription>
        </DrawerHeader>


        <ProductForm
          class="min-h-0 flex-1 px-5 pb-4"
          :product="formProduct"
          :mode="formMode"
          :is-loading="
            productsStore.isCreating || productsStore.isUpdating || productsStore.isSavingCost
          "
          :error-message="formError"
          :options="productsStore.options"
          :suppliers="suppliersStore.suppliers"
          @submit="handleSubmit"
          @cancel="handleCancel"
        />
      </DrawerContent>
    </Drawer>
  </div>
</template>
