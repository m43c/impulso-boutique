import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { hasAnyPermission } from '@/utils/permissions'
import { toast } from 'vue-sonner'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    // Public routes
    {
      path: '/',
      redirect: { name: 'login' },
    },
    {
      path: '/login',
      name: 'login',
      component: () => import('@/views/LoginView.vue'),
    },
    // Private routes
    {
      path: '/',
      component: () => import('@/layouts/AppLayout.vue'),
      meta: { requiresAuth: true },
      children: [
        {
          path: 'home',
          name: 'home',
          component: () => import('@/views/HomeView.vue'),
          meta: { title: 'Inicio' },
        },
        // User routes
        {
          path: 'users',
          name: 'users',
          component: () => import('@/views/users/UsersView.vue'),
          meta: { title: 'Usuarios', permissions: ['users:view'] },
        },
        {
          path: 'profile',
          name: 'profile',
          component: () => import('@/views/users/ProfileView.vue'),
          meta: { title: 'Perfil' },
        },
        // Product routes
        {
          path: 'products',
          name: 'products',
          component: () => import('@/views/products/ProductsView.vue'),
          meta: { title: 'Productos' },
        },
        // Supplier routes
        {
          path: 'suppliers',
          name: 'suppliers',
          component: () => import('@/views/SuppliersView.vue'),
          meta: { title: 'Proveedores', permissions: ['suppliers:view'] },
        },
        {
          path: 'products/:id',
          name: 'product-details',
          component: () => import('@/views/products/ProductDetailsView.vue'),
          meta: {
            title: 'Detalles del producto',
            breadcrumb: [{ title: 'Productos', to: { name: 'products' } }],
          },
        },
        // Inventary routes
        {
          path: 'units/:id',
          name: 'unit-details',
          component: () => import('@/views/products/ProductUnitDetailsView.vue'),
          meta: {
            title: 'Detalles de unidad',
            breadcrumb: [{ title: 'Productos', to: { name: 'products' } }],
          },
        },
        {
          path: 'moves',
          name: 'moves',
          component: () => import('@/views/MovesView.vue'),
          meta: { title: 'Movimientos', permissions: ['inventory:view-moves'] },
        },
        // Sales routes
        {
          path: 'sales',
          name: 'sales',
          component: () => import('@/views/sales/SalesView.vue'),
          meta: { title: 'Ventas', permissions: ['sales:view-recent'] },
        },
        {
          path: 'sales/new',
          name: 'sale-new',
          component: () => import('@/views/sales/SaleNewView.vue'),
          meta: {
            title: 'Nueva venta',
            permissions: ['sales:create'],
            breadcrumb: [{ title: 'Ventas', to: { name: 'sales' } }],
          },
        },
        // Cash routes
        {
          path: 'cash',
          name: 'cash',
          component: () => import('@/views/CashView.vue'),
          meta: { title: 'Caja', permissions: ['cash:view'] },
        },
        // Reports routes
        {
          path: 'reports',
          name: 'reports',
          component: () => import('@/views/ReportsView.vue'),
          meta: { title: 'Reportes', permissions: ['reports:view'] },
        },
      ],
    },
    // 404 not found
    {
      path: '/:pathMatch(.*)*',
      name: 'not-found',
      component: () => import('@/views/NotFoundView.vue'),
      meta: { title: 'Página no encontrada' },
    },
  ],
})

router.beforeEach(async (to) => {
  const authStore = useAuthStore()

  await authStore.initialize()

  if (to.name === 'login' && authStore.isAuthenticated) {
    return { name: 'home' }
  }

  if (to.meta.requiresAuth && !authStore.isAuthenticated) {
    return {
      name: 'login',
      query: { redirect: to.fullPath },
    }
  }

  if (to.meta.permissions?.length) {
    const authorized = hasAnyPermission(authStore.role, to.meta.permissions)

    if (!authorized) {
      toast.error('No tienes permisos para acceder a esta sección')
      return { name: 'home' }
    }
  }
})

export default router
