"use client"

import { useState } from "react"
import DashboardLayout from "@/components/dashboard-layout"
import ProductsTable from "@/components/products-table"
import OrdersTable from "@/components/orders-table"
import CategoriesTable from "@/components/categories-table"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import { Package, ShoppingCart, FolderOpen, TrendingUp } from "lucide-react"

export default function MarketplacePage() {
  const [activeTab, setActiveTab] = useState("products")

  return (
    <DashboardLayout>
      <div className="space-y-6">
        {/* Header */}
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-4xl font-bold tracking-tight bg-gradient-to-r from-pink-600 to-purple-600 bg-clip-text text-transparent">
              Marketplace Management
            </h1>
            <p className="text-muted-foreground mt-2">
              Manage postpartum products, orders, and categories
            </p>
          </div>
        </div>

        {/* Overview Cards */}
        <div className="grid grid-cols-1 md:grid-cols-4 gap-4">
          <Card className="border-pink-200 bg-gradient-to-br from-pink-50 to-white hover:shadow-lg transition-shadow cursor-pointer" onClick={() => setActiveTab("products")}>
            <CardHeader className="flex flex-row items-center justify-between pb-2">
              <CardTitle className="text-sm font-medium">Products</CardTitle>
              <Package className="h-5 w-5 text-pink-600" />
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-pink-700">Manage Inventory</div>
              <p className="text-xs text-muted-foreground mt-1">Track stock & pricing</p>
            </CardContent>
          </Card>

          <Card className="border-purple-200 bg-gradient-to-br from-purple-50 to-white hover:shadow-lg transition-shadow cursor-pointer" onClick={() => setActiveTab("orders")}>
            <CardHeader className="flex flex-row items-center justify-between pb-2">
              <CardTitle className="text-sm font-medium">Orders</CardTitle>
              <ShoppingCart className="h-5 w-5 text-purple-600" />
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-purple-700">Process Orders</div>
              <p className="text-xs text-muted-foreground mt-1">Track & fulfill orders</p>
            </CardContent>
          </Card>

          <Card className="border-blue-200 bg-gradient-to-br from-blue-50 to-white hover:shadow-lg transition-shadow cursor-pointer" onClick={() => setActiveTab("categories")}>
            <CardHeader className="flex flex-row items-center justify-between pb-2">
              <CardTitle className="text-sm font-medium">Categories</CardTitle>
              <FolderOpen className="h-5 w-5 text-blue-600" />
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-blue-700">Organize Products</div>
              <p className="text-xs text-muted-foreground mt-1">Manage categories</p>
            </CardContent>
          </Card>

          <Card className="border-green-200 bg-gradient-to-br from-green-50 to-white hover:shadow-lg transition-shadow">
            <CardHeader className="flex flex-row items-center justify-between pb-2">
              <CardTitle className="text-sm font-medium">Analytics</CardTitle>
              <TrendingUp className="h-5 w-5 text-green-600" />
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-green-700">Coming Soon</div>
              <p className="text-xs text-muted-foreground mt-1">Sales insights & reports</p>
            </CardContent>
          </Card>
        </div>

        {/* Main Tabs */}
        <Tabs value={activeTab} onValueChange={setActiveTab} className="space-y-6">
          <TabsList className="grid w-full grid-cols-3 lg:w-auto">
            <TabsTrigger value="products" className="gap-2">
              <Package className="w-4 h-4" />
              Products
            </TabsTrigger>
            <TabsTrigger value="orders" className="gap-2">
              <ShoppingCart className="w-4 h-4" />
              Orders
            </TabsTrigger>
            <TabsTrigger value="categories" className="gap-2">
              <FolderOpen className="w-4 h-4" />
              Categories
            </TabsTrigger>
          </TabsList>

          <TabsContent value="products" className="space-y-4">
            <ProductsTable />
          </TabsContent>

          <TabsContent value="orders" className="space-y-4">
            <OrdersTable />
          </TabsContent>

          <TabsContent value="categories" className="space-y-4">
            <CategoriesTable />
          </TabsContent>
        </Tabs>
      </div>
    </DashboardLayout>
  )
}
