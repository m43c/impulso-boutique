<script setup>
import { computed, ref, watch } from 'vue'
import { useMediaQuery } from '@vueuse/core'
import { z } from 'zod'
import { useForm, Field as VeeField } from 'vee-validate'
import { toTypedSchema } from '@vee-validate/zod'
import { Loader2 } from '@lucide/vue'
import { Alert, AlertDescription } from '@/components/ui/alert'
import { Button } from '@/components/ui/button'
import { Field, FieldError, FieldLabel } from '@/components/ui/field'
import { Input } from '@/components/ui/input'
import { Textarea } from '@/components/ui/textarea'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import {
  Drawer,
  DrawerContent,
  DrawerDescription,
  DrawerHeader,
  DrawerTitle,
} from '@/components/ui/drawer'
import { useCashStore } from '@/stores/cash'
import {
  cashDifferenceClass,
  formatCashAmount,
  formatCashDifference,
  parseCashAmountInput,
  roundCashAmount,
} from '@/utils/cash'
import { getCashErrorMessage, getCashExpectedFromError } from '@/utils/cashErrors'

const props = defineProps({
  open: { type: Boolean, default: false },
  expectedCash: { type: Number, default: 0 },
})

const emit = defineEmits(['update:open', 'success'])

const cashStore = useCashStore()
const isDesktop = useMediaQuery('(min-width: 768px)')

const openModel = computed({
  get: () => props.open,
  set: (value) => emit('update:open', value),
})

const expected = ref(0)
const errorMessage = ref(null)

const formSchema = toTypedSchema(
  z
    .object({
      counted: z.preprocess(
        (value) => (String(value ?? '').trim() === '' ? undefined : parseCashAmountInput(value)),
        z
          .number({
            required_error: 'Ingresa el efectivo contado',
            invalid_type_error: 'Ingresa un monto válido',
          })
          .refine((value) => Number.isInteger(value), 'Ingresa un monto sin centavos'),
      ),
      note: z.string().trim().max(200, `La nota no puede superar 200 caracteres`),
    })
    .superRefine((data, ctx) => {
      if (roundCashAmount(data.counted - expected.value) !== 0 && data.note.length === 0) {
        ctx.addIssue({
          code: 'custom',
          path: ['note'],
          message: 'La diferencia requiere una nota',
        })
      }
    }),
)

const { handleSubmit, resetForm, values } = useForm({
  validationSchema: formSchema,
  initialValues: { counted: '', note: '' },
})

const countedNumber = computed(() => parseCashAmountInput(values.counted))

const difference = computed(() => {
  if (!Number.isFinite(countedNumber.value)) {
    return null
  }

  return roundCashAmount(countedNumber.value - expected.value)
})

const differenceText = computed(() => formatCashDifference(difference.value))

watch(
  () => props.open,
  (isOpen) => {
    if (!isOpen) {
      return
    }

    expected.value = Number(props.expectedCash ?? 0)
    errorMessage.value = null
    resetForm({ values: { counted: '', note: '' } })
  },
)

const onSubmit = handleSubmit(async (formValues) => {
  errorMessage.value = null

  try {
    await cashStore.registerCashClosing({
      countedCash: formValues.counted,
      expectedCash: expected.value,
      note: formValues.note || null,
    })

    emit('success')
    openModel.value = false
  } catch (error) {
    console.error('Error al cerrar la caja:', error)

    if (error?.code === 'S8002') {
      const nextExpected = getCashExpectedFromError(error)

      if (nextExpected !== null) {
        expected.value = nextExpected
        errorMessage.value = `El efectivo esperado cambió a ${formatCashAmount(nextExpected)}. Revisa el monto contado.`
      } else {
        errorMessage.value =
          'El efectivo esperado cambió. Actualiza el resumen e inténtalo de nuevo.'
      }

      return
    }

    errorMessage.value = getCashErrorMessage(error, 'No se pudo cerrar la caja')
  }
})

function handleCancel() {
  errorMessage.value = null
  openModel.value = false
}
</script>

<template>
  <Dialog v-if="isDesktop" v-model:open="openModel">
    <!-- Desktop view -->
    <DialogContent class="gap-0 overflow-hidden p-0 sm:max-w-sm">
      <DialogHeader class="border-border/60 px-6 pt-6">
        <DialogTitle class="text-[13px]">Cerrar caja</DialogTitle>
        <DialogDescription class="pb-3 text-xs">
          Confirma el efectivo contado del período actual.
        </DialogDescription>
      </DialogHeader>
      <div class="flex min-w-0 flex-col gap-3 px-6">
        <!-- Error message -->
        <Alert v-if="errorMessage" variant="destructive" class="px-2.5 pt-1.5 pb-2">
          <AlertDescription class="text-xs">{{ errorMessage }}</AlertDescription>
        </Alert>
        <!-- Expected cash -->
        <div
          class="border-border/60 bg-muted/40 flex items-center justify-between rounded-md border px-3 py-2 text-xs"
        >
          <span class="text-muted-foreground">Efectivo esperado</span>
          <span class="font-mono font-medium">{{ formatCashAmount(expected) }}</span>
        </div>
        <!-- Counted cash -->
        <VeeField v-slot="{ componentField, errors }" name="counted">
          <Field :data-invalid="!!errors.length">
            <FieldLabel for="cash-closing-counted" class="text-xs">Efectivo contado</FieldLabel>
            <div class="relative">
              <span
                class="text-muted-foreground pointer-events-none absolute top-1/2 left-3 -translate-y-1/2 text-xs"
              >
                Bs.
              </span>
              <Input
                id="cash-closing-counted"
                v-bind="componentField"
                type="text"
                inputmode="numeric"
                autocomplete="off"
                placeholder="0"
                class="pl-9 text-xs!"
                :aria-invalid="!!errors.length"
                aria-required="true"
                @keyup.enter="onSubmit"
              />
            </div>
            <FieldError v-if="errors.length" :errors="[errors[0]]" class="text-xs" />
          </Field>
        </VeeField>
        <!-- Difference -->
        <div class="flex items-center justify-between gap-3 text-xs">
          <span class="text-muted-foreground">Diferencia</span>
          <span class="font-mono font-medium" :class="cashDifferenceClass(difference)">
            {{ differenceText }}
          </span>
        </div>
        <!-- Note -->
        <VeeField v-slot="{ componentField, errors }" name="note">
          <Field :data-invalid="!!errors.length">
            <FieldLabel for="cash-closing-note" class="text-xs">Nota</FieldLabel>
            <Textarea
              id="cash-closing-note"
              v-bind="componentField"
              placeholder="Obligatoria si hay diferencia"
              rows="3"
              class="field-sizing-fixed max-h-32 min-h-20 resize-none overflow-y-auto text-xs! wrap-anywhere"
              :aria-invalid="!!errors.length"
            />
            <FieldError v-if="errors.length" :errors="[errors[0]]" class="text-xs" />
          </Field>
        </VeeField>
        <!-- Hint -->
        <p class="text-muted-foreground text-xs">
          Al cerrar se guarda un resumen del período. Esta acción no se puede deshacer.
        </p>
      </div>
      <!-- Action buttons -->
      <div
        class="border-border/60 flex flex-col-reverse gap-2 px-6 py-6 sm:flex-row sm:justify-end"
      >
        <Button
          type="button"
          size="sm"
          variant="outline"
          :disabled="cashStore.isRegisteringClosing"
          @click="handleCancel"
        >
          <span class="text-xs">Cancelar</span>
        </Button>
        <Button
          type="button"
          size="sm"
          :disabled="cashStore.isRegisteringClosing"
          @click="onSubmit"
        >
          <Loader2 v-if="cashStore.isRegisteringClosing" class="h-4 w-4 animate-spin" />
          <span class="text-xs">
            {{ cashStore.isRegisteringClosing ? 'Cerrando caja…' : 'Cerrar caja' }}
          </span>
        </Button>
      </div>
    </DialogContent>
  </Dialog>
  <!-- Mobile view -->
  <Drawer v-else v-model:open="openModel">
    <DrawerContent class="max-h-[85vh]">
      <DrawerHeader class="border-border/60 px-6 pb-2 text-left">
        <DrawerTitle>Cerrar caja</DrawerTitle>
        <DrawerDescription>Confirma el efectivo contado del período actual.</DrawerDescription>
      </DrawerHeader>
      <div class="flex min-w-0 flex-col gap-4 overflow-y-auto px-6 pb-6">
        <!-- Error message -->
        <Alert v-if="errorMessage" variant="destructive">
          <AlertDescription>{{ errorMessage }}</AlertDescription>
        </Alert>
        <!-- Expected cash -->
        <div
          class="border-border/60 bg-muted/40 flex items-center justify-between rounded-md border px-3 py-2 text-sm"
        >
          <span class="text-muted-foreground">Efectivo esperado</span>
          <span class="font-mono font-medium">{{ formatCashAmount(expected) }}</span>
        </div>
        <!-- Counted cash -->
        <VeeField v-slot="{ componentField, errors }" name="counted">
          <Field :data-invalid="!!errors.length">
            <FieldLabel for="cash-closing-counted-mobile">Efectivo contado</FieldLabel>
            <div class="relative">
              <span
                class="text-muted-foreground pointer-events-none absolute top-1/2 left-3 -translate-y-1/2 text-[15px]"
              >
                Bs.
              </span>
              <Input
                id="cash-closing-counted-mobile"
                v-bind="componentField"
                type="text"
                inputmode="numeric"
                autocomplete="off"
                placeholder="0"
                class="pl-9 text-sm"
                :aria-invalid="!!errors.length"
                aria-required="true"
              />
            </div>
            <FieldError v-if="errors.length" :errors="[errors[0]]" />
          </Field>
        </VeeField>
        <!-- Difference -->
        <div class="flex items-center justify-between gap-3 text-sm">
          <span class="text-muted-foreground">Diferencia</span>
          <span class="font-mono font-medium" :class="cashDifferenceClass(difference)">
            {{ differenceText }}
          </span>
        </div>
        <!-- Note -->
        <VeeField v-slot="{ componentField, errors }" name="note">
          <Field :data-invalid="!!errors.length">
            <FieldLabel for="cash-closing-note-mobile">Nota</FieldLabel>
            <Textarea
              id="cash-closing-note-mobile"
              v-bind="componentField"
              placeholder="Obligatoria si hay diferencia"
              rows="3"
              class="field-sizing-fixed max-h-32 min-h-20 resize-none overflow-y-auto text-sm wrap-anywhere"
              :aria-invalid="!!errors.length"
            />
            <FieldError v-if="errors.length" :errors="[errors[0]]" />
          </Field>
        </VeeField>
        <!-- Hint -->
        <p class="text-muted-foreground text-xs">
          Al cerrar se guarda un resumen del período. Esta acción no se puede deshacer.
        </p>
        <!-- Actions buttons -->
        <div class="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
          <Button
            type="button"
            variant="outline"
            :disabled="cashStore.isRegisteringClosing"
            @click="handleCancel"
          >
            Cancelar
          </Button>
          <Button type="button" :disabled="cashStore.isRegisteringClosing" @click="onSubmit">
            <Loader2 v-if="cashStore.isRegisteringClosing" class="h-4 w-4 animate-spin" />
            {{ cashStore.isRegisteringClosing ? 'Cerrando caja…' : 'Cerrar caja' }}
          </Button>
        </div>
      </div>
    </DrawerContent>
  </Drawer>
</template>
