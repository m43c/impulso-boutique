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
import { formatCashAmount, parseCashAmountInput, roundCashAmount } from '@/utils/cash'
import { getCashErrorMessage, getCashExpectedFromError } from '@/utils/cashErrors'

const props = defineProps({
  open: { type: Boolean, default: false },
  type: { type: String, default: 'deposit' },
  expectedCash: { type: Number, default: 0 },
})

const emit = defineEmits(['update:open', 'success'])

const cashStore = useCashStore()
const isDesktop = useMediaQuery('(min-width: 768px)')

const openModel = computed({
  get: () => props.open,
  set: (value) => emit('update:open', value),
})

const isWithdrawal = computed(() => props.type === 'withdrawal')
const title = computed(() => (isWithdrawal.value ? 'Registrar retiro' : 'Registrar ingreso'))
const description = computed(() =>
  isWithdrawal.value
    ? 'El monto se descuenta del efectivo esperado.'
    : 'El monto se suma al efectivo esperado.',
)
const notePlaceholder = computed(() =>
  isWithdrawal.value ? 'Retiro para depósito bancario' : 'Reposición de efectivo para cambio',
)
const infoText = computed(() =>
  isWithdrawal.value
    ? 'El retiro no puede superar el efectivo esperado actual.'
    : 'La nota es obligatoria para dejar registro del movimiento.',
)

const submitLabel = computed(() => {
  if (cashStore.isRegisteringMove) {
    return isWithdrawal.value ? 'Registrando retiro…' : 'Registrando ingreso…'
  }

  return isWithdrawal.value ? 'Registrar retiro' : 'Registrar ingreso'
})

const errorMessage = ref(null)

const formSchema = toTypedSchema(
  z
    .object({
      amount: z.preprocess(
        (value) => (String(value ?? '').trim() === '' ? undefined : parseCashAmountInput(value)),
        z
          .number({
            required_error: 'Ingresa el monto',
            invalid_type_error: 'Ingresa un monto válido',
          })
          .positive('El monto debe ser mayor a 0')
          .refine((value) => Number.isInteger(value), 'Ingresa un monto sin centavos'),
      ),
      note: z
        .string()
        .trim()
        .min(1, 'La nota es obligatoria')
        .max(200, 'La nota no puede superar 200 caracteres'),
    })
    .superRefine((data, ctx) => {
      if (
        isWithdrawal.value &&
        roundCashAmount(data.amount) > roundCashAmount(props.expectedCash)
      ) {
        ctx.addIssue({
          code: 'custom',
          path: ['amount'],
          message: 'El retiro supera el efectivo disponible',
        })
      }
    }),
)

const { handleSubmit, resetForm } = useForm({
  validationSchema: formSchema,
  initialValues: { amount: '', note: '' },
})

watch(
  () => props.open,
  (isOpen) => {
    if (!isOpen) {
      return
    }

    errorMessage.value = null
    resetForm({ values: { amount: '', note: '' } })
  },
)

const onSubmit = handleSubmit(async (formValues) => {
  errorMessage.value = null

  try {
    await cashStore.registerCashMove({
      type: props.type,
      amount: formValues.amount,
      note: formValues.note,
    })

    emit('success', { type: props.type })
    openModel.value = false
  } catch (error) {
    console.error('Error al registrar movimiento de caja:', error)

    if (error?.code === 'S8003') {
      const nextExpected = getCashExpectedFromError(error)

      errorMessage.value =
        nextExpected !== null
          ? `El retiro supera el efectivo esperado (${formatCashAmount(nextExpected)})`
          : 'El retiro supera el efectivo esperado'

      return
    }

    errorMessage.value = getCashErrorMessage(
      error,
      isWithdrawal.value ? 'No se pudo registrar el retiro' : 'No se pudo registrar el ingreso',
    )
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
        <DialogTitle class="text-[13px]">{{ title }}</DialogTitle>
        <DialogDescription class="pb-3 text-xs">{{ description }}</DialogDescription>
      </DialogHeader>
      <div class="flex min-w-0 flex-col gap-3 px-6">
        <!-- Error message -->
        <Alert v-if="errorMessage" variant="destructive" class="px-2.5 pt-1.5 pb-2">
          <AlertDescription class="text-xs">{{ errorMessage }}</AlertDescription>
        </Alert>
        <!-- Amount -->
        <VeeField v-slot="{ componentField, errors }" name="amount">
          <Field :data-invalid="!!errors.length">
            <FieldLabel for="cash-move-amount" class="text-xs">Monto</FieldLabel>
            <div class="relative">
              <span
                class="text-muted-foreground pointer-events-none absolute top-1/2 left-3 -translate-y-1/2 text-xs"
              >
                Bs.
              </span>
              <Input
                id="cash-move-amount"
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
            <p v-if="isWithdrawal" class="text-muted-foreground text-xs">
              Disponible: {{ formatCashAmount(expectedCash) }}
            </p>
          </Field>
        </VeeField>
        <!-- Note -->
        <VeeField v-slot="{ componentField, errors }" name="note">
          <Field :data-invalid="!!errors.length">
            <FieldLabel for="cash-move-note" class="text-xs">Nota</FieldLabel>
            <Textarea
              id="cash-move-note"
              v-bind="componentField"
              :placeholder="notePlaceholder"
              rows="3"
              class="field-sizing-fixed max-h-32 min-h-20 resize-none overflow-y-auto text-xs! wrap-anywhere"
              :aria-invalid="!!errors.length"
              aria-required="true"
            />
            <FieldError v-if="errors.length" :errors="[errors[0]]" class="text-xs" />
          </Field>
        </VeeField>
        <!-- Hint -->
        <p class="text-muted-foreground text-xs">{{ infoText }}</p>
      </div>
      <!-- Action buttons -->
      <div
        class="border-border/60 flex flex-col-reverse gap-2 px-6 py-6 sm:flex-row sm:justify-end"
      >
        <Button
          type="button"
          size="sm"
          variant="outline"
          :disabled="cashStore.isRegisteringMove"
          @click="handleCancel"
        >
          <span class="text-xs">Cancelar</span>
        </Button>
        <Button type="button" size="sm" :disabled="cashStore.isRegisteringMove" @click="onSubmit">
          <Loader2 v-if="cashStore.isRegisteringMove" class="h-4 w-4 animate-spin" />
          <span class="text-xs">{{ submitLabel }}</span>
        </Button>
      </div>
    </DialogContent>
  </Dialog>
  <!-- Mobile view -->
  <Drawer v-else v-model:open="openModel">
    <DrawerContent class="max-h-[85vh]">
      <DrawerHeader class="border-border/60 px-6 pb-2 text-left">
        <DrawerTitle>{{ title }}</DrawerTitle>
        <DrawerDescription>{{ description }}</DrawerDescription>
      </DrawerHeader>
      <div class="flex min-w-0 flex-col gap-4 overflow-y-auto px-6 pb-6">
        <!-- Error message -->
        <Alert v-if="errorMessage" variant="destructive">
          <AlertDescription>{{ errorMessage }}</AlertDescription>
        </Alert>
        <!-- Amount -->
        <VeeField v-slot="{ componentField, errors }" name="amount">
          <Field :data-invalid="!!errors.length">
            <FieldLabel for="cash-move-amount-mobile">Monto</FieldLabel>
            <div class="relative">
              <span
                class="text-muted-foreground pointer-events-none absolute top-1/2 left-3 -translate-y-1/2 text-[15px]"
              >
                Bs.
              </span>
              <Input
                id="cash-move-amount-mobile"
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
            <p v-if="isWithdrawal" class="text-muted-foreground text-xs">
              Disponible: {{ formatCashAmount(expectedCash) }}
            </p>
          </Field>
        </VeeField>
        <!-- Note -->
        <VeeField v-slot="{ componentField, errors }" name="note">
          <Field :data-invalid="!!errors.length">
            <FieldLabel for="cash-move-note-mobile">Nota</FieldLabel>
            <Textarea
              id="cash-move-note-mobile"
              v-bind="componentField"
              :placeholder="notePlaceholder"
              rows="3"
              class="field-sizing-fixed text-sm max-h-32 min-h-20 resize-none overflow-y-auto wrap-anywhere"
              :aria-invalid="!!errors.length"
              aria-required="true"
            />
            <FieldError v-if="errors.length" :errors="[errors[0]]" />
          </Field>
        </VeeField>
        <p class="text-muted-foreground text-xs">{{ infoText }}</p>
        <!-- Action buttons -->
        <div class="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
          <Button
            type="button"
            variant="outline"
            :disabled="cashStore.isRegisteringMove"
            @click="handleCancel"
          >
            Cancelar
          </Button>
          <Button type="button" :disabled="cashStore.isRegisteringMove" @click="onSubmit">
            <Loader2 v-if="cashStore.isRegisteringMove" class="h-4 w-4 animate-spin" />
            {{ submitLabel }}
          </Button>
        </div>
      </div>
    </DrawerContent>
  </Drawer>
</template>
