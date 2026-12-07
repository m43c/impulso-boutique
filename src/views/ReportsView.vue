<script setup>
import { onUnmounted, ref } from 'vue'
import { Boxes, Package, ShoppingBag, Users } from '@lucide/vue'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import InventoryReportTab from '@/components/reports/InventoryReportTab.vue'
import ProductsReportTab from '@/components/reports/ProductsReportTab.vue'
import SalesReportTab from '@/components/reports/SalesReportTab.vue'
import SellersReportTab from '@/components/reports/SellersReportTab.vue'
import { useReportsStore } from '@/stores/reports'

const reportsStore = useReportsStore()

const activeTab = ref('sales')

const tabs = [
  { value: 'sales', label: 'Ventas', icon: ShoppingBag },
  { value: 'inventory', label: 'Inventario', icon: Boxes },
  { value: 'products', label: 'Productos', icon: Package },
  { value: 'sellers', label: 'Vendedores', icon: Users },
]

onUnmounted(() => {
  reportsStore.clear()
})
</script>

<template>
  <div class="flex min-h-0 flex-1 flex-col gap-4 overflow-y-auto px-6 pb-5">
    <Tabs v-model="activeTab" class="flex flex-col gap-4">
      <TabsList
        class="border-border/60 inline-flex h-auto w-full items-center justify-start gap-0 rounded-md border bg-transparent p-0.5 sm:w-auto"
      >
        <TabsTrigger
          v-for="tab in tabs"
          :key="tab.value"
          :value="tab.value"
          class="text-muted-foreground hover:text-foreground data-[state=active]:text-foreground dark:data-[state=active]:bg-muted flex-1 rounded px-3 py-2 text-xs font-medium transition data-[state=active]:bg-zinc-100 data-[state=active]:shadow-none sm:flex-none sm:py-1.5"
        >
          <component :is="tab.icon" class="hidden h-3.5 w-3.5 sm:block" />
          {{ tab.label }}
        </TabsTrigger>
      </TabsList>
      <TabsContent value="sales" class="m-0 focus-visible:outline-none">
        <SalesReportTab />
      </TabsContent>
      <TabsContent value="inventory" class="m-0 focus-visible:outline-none">
        <InventoryReportTab />
      </TabsContent>
      <TabsContent value="products" class="m-0 focus-visible:outline-none">
        <ProductsReportTab />
      </TabsContent>
      <TabsContent value="sellers" class="m-0 focus-visible:outline-none">
        <SellersReportTab />
      </TabsContent>
    </Tabs>
  </div>
</template>
