"use client"

import { useState, useMemo } from "react"
import { Plus, Search, MoreVertical, Edit2, Trash2, Eye, TrendingUp, ShoppingCart, AlertCircle } from "lucide-react"
import { Button } from "@/components/ui/button"
import { Card, CardContent } from "@/components/ui/card"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog"
import { DropdownMenu, DropdownMenuContent, DropdownMenuTrigger, DropdownMenuItem } from "@/components/ui/dropdown-menu"
import { useProducts, useOrders, useVendors } from "@/hooks/use-marketplace"

export default function MarketplaceManagement() {
  const { products, loading: productsLoading } = useProducts()
  const { orders, loading: ordersLoading } = useOrders()
  const { vendors, loading: vendorsLoading } = useVendors()

  const [mockProducts] = useState([
    {
      id: 1,
      name: "Prenatal Vitamins Pack",
      category: "Supplements",
      vendor: "Health Plus",
      price: "$24.99",
      stock: 145,
      sales: 428,
      rating: 4.7,
      status: "Active",
    },
    {
      id: 2,
      name: "Nursing Pillow",
      category: "Maternity",
      vendor: "Comfort Care",
      price: "$34.99",
      stock: 52,
      sales: 287,
      rating: 4.9,
      status: "Active",
    },
    {
      id: 3,
      name: "Postpartum Recovery Kit",
      category: "Recovery",
      vendor: "Wellness Pro",
      price: "$89.99",
      stock: 18,
      sales: 92,
      rating: 4.8,
      status: "Active",
    },
    {
      id: 4,
      name: "Baby Care Bundle",
      category: "Baby Care",
      vendor: "Little Stars",
      price: "$59.99",
      stock: 0,
      sales: 156,
      rating: 4.6,
      status: "Out of Stock",
    },
    {
      id: 5,
      name: "Organic Lactation Cookies",
      category: "Nutrition",
      vendor: "Nature's Best",
      price: "$18.99",
      stock: 234,
      sales: 612,
      rating: 4.9,
      status: "Active",
    },
  ])

  const [searchTerm, setSearchTerm] = useState("")
  const [dialogOpen, setDialogOpen] = useState(false)
  const [activeTab, setActiveTab] = useState("products")

  const getStatusColor = (status: string) => {
    switch (status) {
      case "Active":
      case "Verified":
      case "Delivered":
        return "bg-green-500/20 text-green-500"
      case "Processing":
      case "Pending Review":
      case "Pending":
        return "bg-yellow-500/20 text-yellow-500"
      case "Shipped":
        return "bg-blue-500/20 text-blue-500"
      case "Out of Stock":
      case "Inactive":
      case "Cancelled":
        return "bg-red-500/20 text-red-500"
      default:
        return "bg-gray-500/20 text-gray-500"
    }
  }

  // Use real products if available, otherwise fallback to mock data
  const displayProducts = products.length > 0 ? products : mockProducts

  // Calculate out of stock items
  const outOfStockCount = useMemo(() => {
    return displayProducts.filter(p =>
      p.status === 'Inactive' || p.stock === 0
    ).length
  }, [displayProducts])

  // Filter products based on search term
  const filteredProducts = useMemo(() => {
    if (!searchTerm) return displayProducts
    const term = searchTerm.toLowerCase()
    return displayProducts.filter(p =>
      p.name.toLowerCase().includes(term) ||
      p.category.toLowerCase().includes(term) ||
      p.vendor.toLowerCase().includes(term)
    )
  }, [displayProducts, searchTerm])

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-3xl font-bold text-foreground">Marketplace Management</h1>
        <p className="text-muted-foreground mt-2">Manage products, orders, and vendors</p>
      </div>

      {/* Marketplace Overview Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground">Total Products</p>
                <p className="text-2xl font-bold mt-2 text-blue-500">
                  {productsLoading ? "..." : displayProducts.length}
                </p>
              </div>
              <ShoppingCart className="w-8 h-8 text-blue-500/20" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground">Total Orders</p>
                <p className="text-2xl font-bold mt-2 text-purple-500">
                  {ordersLoading ? "..." : orders.length}
                </p>
              </div>
              <ShoppingCart className="w-8 h-8 text-purple-500/20" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground">Active Vendors</p>
                <p className="text-2xl font-bold mt-2 text-pink-500">
                  {vendorsLoading ? "..." : vendors.length}
                </p>
              </div>
              <TrendingUp className="w-8 h-8 text-pink-500/20" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground">Out of Stock</p>
                <p className="text-2xl font-bold mt-2 text-red-500">
                  {productsLoading ? "..." : outOfStockCount}
                </p>
              </div>
              <AlertCircle className="w-8 h-8 text-red-500/20" />
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Tabs for Different Views */}
      <Card className="bg-card border-border">
        <Tabs defaultValue="products" value={activeTab} onValueChange={setActiveTab}>
          <TabsList className="w-full justify-start border-b border-border bg-transparent p-0 rounded-none">
            <TabsTrigger
              value="products"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Products
            </TabsTrigger>
            <TabsTrigger
              value="orders"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Orders
            </TabsTrigger>
            <TabsTrigger
              value="vendors"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Vendors
            </TabsTrigger>
          </TabsList>

          {/* Products Tab */}
          <TabsContent value="products" className="space-y-4 p-6">
            <div className="flex items-center justify-between">
              <div className="relative flex-1 max-w-xs">
                <Search className="absolute left-3 top-3 w-4 h-4 text-muted-foreground" />
                <input
                  type="text"
                  placeholder="Search products..."
                  value={searchTerm}
                  onChange={(e) => setSearchTerm(e.target.value)}
                  className="w-full pl-10 pr-4 py-2 bg-background border border-border rounded-lg text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                />
              </div>
              <Dialog open={dialogOpen} onOpenChange={setDialogOpen}>
                <DialogTrigger asChild>
                  <Button className="gap-2 ml-4">
                    <Plus className="w-4 h-4" />
                    Add Product
                  </Button>
                </DialogTrigger>
                <DialogContent className="bg-card border-border">
                  <DialogHeader>
                    <DialogTitle>Add New Product</DialogTitle>
                    <DialogDescription>Add a new product to the marketplace</DialogDescription>
                  </DialogHeader>
                  <div className="space-y-4 py-4">
                    <div>
                      <label className="text-sm font-medium text-foreground">Product Name</label>
                      <input
                        type="text"
                        placeholder="Product name"
                        className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                      />
                    </div>
                    <div>
                      <label className="text-sm font-medium text-foreground">Category</label>
                      <select className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground focus:outline-none focus:ring-2 focus:ring-accent">
                        <option>Supplements</option>
                        <option>Maternity</option>
                        <option>Recovery</option>
                        <option>Baby Care</option>
                        <option>Nutrition</option>
                      </select>
                    </div>
                    <div>
                      <label className="text-sm font-medium text-foreground">Price</label>
                      <input
                        type="text"
                        placeholder="$0.00"
                        className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                      />
                    </div>
                    <div>
                      <label className="text-sm font-medium text-foreground">Stock Quantity</label>
                      <input
                        type="number"
                        placeholder="0"
                        className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                      />
                    </div>
                    <div className="flex gap-2 pt-4">
                      <Button variant="outline" onClick={() => setDialogOpen(false)}>
                        Cancel
                      </Button>
                      <Button onClick={() => setDialogOpen(false)}>Add Product</Button>
                    </div>
                  </div>
                </DialogContent>
              </Dialog>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-border bg-muted/50">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Product Name</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Category</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Vendor</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Price</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Stock</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Sales</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Rating</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Status</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {productsLoading ? (
                    <tr>
                      <td colSpan={9} className="px-6 py-8 text-center text-muted-foreground">
                        Loading products...
                      </td>
                    </tr>
                  ) : filteredProducts.length === 0 ? (
                    <tr>
                      <td colSpan={9} className="px-6 py-8 text-center text-muted-foreground">
                        No products found
                      </td>
                    </tr>
                  ) : (
                    filteredProducts.map((product) => (
                      <tr key={product.id} className="border-b border-border hover:bg-muted/50 transition-colors">
                        <td className="px-6 py-3 text-sm text-foreground">{product.name}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{product.category}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{product.vendor}</td>
                        <td className="px-6 py-3 text-sm font-medium text-foreground">{product.price}</td>
                        <td className="px-6 py-3 text-sm text-foreground">{product.stock}</td>
                        <td className="px-6 py-3 text-sm text-blue-500 font-medium">{product.sales}</td>
                        <td className="px-6 py-3 text-sm text-yellow-500">★ {product.rating}</td>
                        <td className="px-6 py-3 text-sm">
                          <span
                            className={`px-3 py-1 rounded-full text-xs font-medium ${getStatusColor(product.status)}`}
                          >
                            {product.status}
                          </span>
                        </td>
                        <td className="px-6 py-3 text-sm">
                          <DropdownMenu>
                            <DropdownMenuTrigger asChild>
                              <Button variant="ghost" size="sm">
                                <MoreVertical className="w-4 h-4" />
                              </Button>
                            </DropdownMenuTrigger>
                            <DropdownMenuContent align="end" className="bg-card border-border">
                              <DropdownMenuItem className="text-foreground">
                                <Eye className="w-4 h-4 mr-2" />
                                View Details
                              </DropdownMenuItem>
                              <DropdownMenuItem className="text-foreground">
                                <Edit2 className="w-4 h-4 mr-2" />
                                Edit
                              </DropdownMenuItem>
                              <DropdownMenuItem className="text-destructive">
                                <Trash2 className="w-4 h-4 mr-2" />
                                Remove
                              </DropdownMenuItem>
                            </DropdownMenuContent>
                          </DropdownMenu>
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </TabsContent>

          {/* Orders Tab */}
          <TabsContent value="orders" className="space-y-4 p-6">
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-border bg-muted/50">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Order ID</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Customer</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Product</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Quantity</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Total</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Date</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Status</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {ordersLoading ? (
                    <tr>
                      <td colSpan={8} className="px-6 py-8 text-center text-muted-foreground">
                        Loading orders...
                      </td>
                    </tr>
                  ) : orders.length === 0 ? (
                    <tr>
                      <td colSpan={8} className="px-6 py-8 text-center text-muted-foreground">
                        No orders found
                      </td>
                    </tr>
                  ) : (
                    orders.map((order) => (
                      <tr key={order.id} className="border-b border-border hover:bg-muted/50 transition-colors">
                        <td className="px-6 py-3 text-sm font-medium text-foreground">{order.orderId}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{order.customer}</td>
                        <td className="px-6 py-3 text-sm text-foreground">{order.product}</td>
                        <td className="px-6 py-3 text-sm text-foreground">{order.quantity}</td>
                        <td className="px-6 py-3 text-sm font-medium text-foreground">{order.total}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{order.date}</td>
                        <td className="px-6 py-3 text-sm">
                          <span className={`px-3 py-1 rounded-full text-xs font-medium ${getStatusColor(order.status)}`}>
                            {order.status}
                          </span>
                        </td>
                        <td className="px-6 py-3 text-sm">
                          <Button variant="ghost" size="sm">
                            <MoreVertical className="w-4 h-4" />
                          </Button>
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </TabsContent>

          {/* Vendors Tab */}
          <TabsContent value="vendors" className="space-y-4 p-6">
            {vendorsLoading ? (
              <div className="text-center py-8 text-muted-foreground">
                Loading vendors...
              </div>
            ) : vendors.length === 0 ? (
              <div className="text-center py-8 text-muted-foreground">
                No vendors found
              </div>
            ) : (
              <div className="grid gap-4">
                {vendors.map((vendor) => (
                  <Card key={vendor.id} className="bg-background border-border">
                    <CardContent className="pt-6">
                      <div className="flex items-start justify-between">
                        <div className="flex-1">
                          <p className="text-lg font-semibold text-foreground">{vendor.name}</p>
                          <p className="text-sm text-muted-foreground mt-1">{vendor.email}</p>
                          <div className="flex items-center gap-6 mt-3">
                            <div>
                              <p className="text-xs text-muted-foreground">Products Listed</p>
                              <p className="text-sm font-semibold text-blue-500">{vendor.products || 0}</p>
                            </div>
                            <div>
                              <p className="text-xs text-muted-foreground">Total Sales</p>
                              <p className="text-sm font-semibold text-green-500">PKR {vendor.totalSales || 0}</p>
                            </div>
                            <div>
                              <p className="text-xs text-muted-foreground">Rating</p>
                              <p className="text-sm font-semibold text-yellow-500">★ {vendor.rating || 0}</p>
                            </div>
                          </div>
                        </div>
                        <div className="text-right">
                          <span className={`px-3 py-1 rounded-full text-xs font-medium ${getStatusColor(vendor.status)}`}>
                            {vendor.status}
                          </span>
                          <Button variant="outline" size="sm" className="mt-3 bg-transparent">
                            View Profile
                          </Button>
                        </div>
                      </div>
                    </CardContent>
                  </Card>
                ))}
              </div>
            )}
          </TabsContent>
        </Tabs>
      </Card>
    </div>
  )
}
