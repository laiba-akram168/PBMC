"use client"

import { useState, useEffect } from "react"
import { collection, updateDoc, doc, Timestamp, query, orderBy, onSnapshot } from "firebase/firestore"
import { db } from "@/lib/firebase"
import { Order } from "@/lib/types"
import { Button } from "@/components/ui/button"
import { Input } from "@/components/ui/input"
import { Label } from "@/components/ui/label"
import { Textarea } from "@/components/ui/textarea"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table"
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select"
import { Badge } from "@/components/ui/badge"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs"
import { Search, Eye, Package, TrendingUp, DollarSign, Clock, CheckCircle, XCircle, Truck } from "lucide-react"
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card"

export default function OrdersTable() {
  const [orders, setOrders] = useState<Order[]>([])
  const [loading, setLoading] = useState(true)
  const [searchTerm, setSearchTerm] = useState("")
  const [selectedOrder, setSelectedOrder] = useState<Order | null>(null)
  const [isViewDialogOpen, setIsViewDialogOpen] = useState(false)
  const [isUpdateStatusDialogOpen, setIsUpdateStatusDialogOpen] = useState(false)
  const [activeTab, setActiveTab] = useState("all")
  const [submitting, setSubmitting] = useState(false)

  // Form state for status update
  const [statusFormData, setStatusFormData] = useState({
    status: "" as Order['status'],
    trackingNumber: "",
    adminNotes: ""
  })

  // Real-time orders listener
  useEffect(() => {
    const q = query(collection(db, "Orders"), orderBy("createdAt", "desc"))
    const unsubscribe = onSnapshot(q, (snapshot) => {
      const ordersData: Order[] = []
      snapshot.forEach((doc) => {
        const data = doc.data()
        ordersData.push({
          id: doc.id,
          orderId: data.orderId || "",
          customer: data.customer || "",
          customerId: data.customerId || "",
          customerEmail: data.customerEmail || "",
          customerPhone: data.customerPhone,
          products: data.products || [],
          subtotal: data.subtotal || 0,
          discount: data.discount || 0,
          tax: data.tax || 0,
          shippingCost: data.shippingCost || 0,
          total: data.total || 0,
          status: data.status || "pending",
          paymentStatus: data.paymentStatus || "pending",
          paymentMethod: data.paymentMethod,
          shippingAddress: data.shippingAddress || {},
          billingAddress: data.billingAddress,
          trackingNumber: data.trackingNumber,
          notes: data.notes,
          adminNotes: data.adminNotes,
          createdAt: data.createdAt,
          updatedAt: data.updatedAt,
          deliveredAt: data.deliveredAt,
          cancelledAt: data.cancelledAt
        })
      })
      setOrders(ordersData)
      setLoading(false)
    })

    return () => unsubscribe()
  }, [])

  const filteredOrders = orders.filter(order => {
    const matchesSearch = order.orderId.toLowerCase().includes(searchTerm.toLowerCase()) ||
                         order.customer.toLowerCase().includes(searchTerm.toLowerCase()) ||
                         order.customerEmail.toLowerCase().includes(searchTerm.toLowerCase())
    
    if (activeTab === "all") return matchesSearch
    if (activeTab === "pending") return matchesSearch && order.status === "pending"
    if (activeTab === "processing") return matchesSearch && order.status === "processing"
    if (activeTab === "shipped") return matchesSearch && order.status === "shipped"
    if (activeTab === "delivered") return matchesSearch && order.status === "delivered"
    if (activeTab === "cancelled") return matchesSearch && (order.status === "cancelled" || order.status === "refunded")
    
    return matchesSearch
  })

  const stats = {
    total: orders.length,
    pending: orders.filter(o => o.status === "pending").length,
    processing: orders.filter(o => o.status === "processing").length,
    shipped: orders.filter(o => o.status === "shipped").length,
    delivered: orders.filter(o => o.status === "delivered").length,
    totalRevenue: orders
      .filter(o => o.paymentStatus === "completed")
      .reduce((sum, o) => sum + o.total, 0)
  }

  const handleUpdateStatus = async () => {
    if (!selectedOrder || !statusFormData.status) {
      alert("Please select a status")
      return
    }

    setSubmitting(true)
    try {
      const orderRef = doc(db, "Orders", selectedOrder.id)
      const updateData: any = {
        status: statusFormData.status,
        updatedAt: Timestamp.now()
      }

      if (statusFormData.trackingNumber) {
        updateData.trackingNumber = statusFormData.trackingNumber
      }

      if (statusFormData.adminNotes) {
        updateData.adminNotes = statusFormData.adminNotes
      }

      if (statusFormData.status === "delivered") {
        updateData.deliveredAt = Timestamp.now()
        updateData.paymentStatus = "completed"
      }

      if (statusFormData.status === "cancelled") {
        updateData.cancelledAt = Timestamp.now()
      }

      await updateDoc(orderRef, updateData)

      setIsUpdateStatusDialogOpen(false)
      setSelectedOrder(null)
      setStatusFormData({ status: "" as Order['status'], trackingNumber: "", adminNotes: "" })
    } catch (error) {
      console.error("Error updating order status:", error)
      alert("Failed to update order status")
    } finally {
      setSubmitting(false)
    }
  }

  const openUpdateStatusDialog = (order: Order) => {
    setSelectedOrder(order)
    setStatusFormData({
      status: order.status,
      trackingNumber: order.trackingNumber || "",
      adminNotes: order.adminNotes || ""
    })
    setIsUpdateStatusDialogOpen(true)
  }

  const getStatusBadge = (status: Order['status']) => {
    const styles: Record<Order['status'], { variant: any; icon: any; className: string }> = {
      pending: { variant: "secondary", icon: Clock, className: "bg-yellow-500/20 text-yellow-700" },
      processing: { variant: "default", icon: Package, className: "bg-blue-500/20 text-blue-700" },
      confirmed: { variant: "default", icon: CheckCircle, className: "bg-green-500/20 text-green-700" },
      shipped: { variant: "default", icon: Truck, className: "bg-purple-500/20 text-purple-700" },
      delivered: { variant: "default", icon: CheckCircle, className: "bg-green-600/20 text-green-800" },
      cancelled: { variant: "destructive", icon: XCircle, className: "bg-red-500/20 text-red-700" },
      refunded: { variant: "destructive", icon: XCircle, className: "bg-red-500/20 text-red-700" }
    }

    const { icon: Icon, className } = styles[status]
    
    return (
      <Badge variant="secondary" className={`gap-1 ${className}`}>
        <Icon className="w-3 h-3" />
        {status.charAt(0).toUpperCase() + status.slice(1)}
      </Badge>
    )
  }

  const getPaymentStatusBadge = (status: Order['paymentStatus']) => {
    const styles: Record<Order['paymentStatus'], string> = {
      pending: "bg-yellow-500/20 text-yellow-700",
      completed: "bg-green-500/20 text-green-700",
      failed: "bg-red-500/20 text-red-700",
      refunded: "bg-gray-500/20 text-gray-700"
    }
    
    return (
      <Badge variant="secondary" className={styles[status]}>
        {status.charAt(0).toUpperCase() + status.slice(1)}
      </Badge>
    )
  }

  if (loading) {
    return <div className="flex items-center justify-center p-8">Loading orders...</div>
  }

  return (
    <div className="space-y-6">
      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-6 gap-4">
        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Total Orders</CardTitle>
            <Package className="h-4 w-4 text-muted-foreground" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold">{stats.total}</div>
          </CardContent>
        </Card>

        <Card className="border-yellow-200 bg-yellow-50">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Pending</CardTitle>
            <Clock className="h-4 w-4 text-yellow-600" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold text-yellow-700">{stats.pending}</div>
          </CardContent>
        </Card>

        <Card className="border-blue-200 bg-blue-50">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Processing</CardTitle>
            <Package className="h-4 w-4 text-blue-600" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold text-blue-700">{stats.processing}</div>
          </CardContent>
        </Card>

        <Card className="border-purple-200 bg-purple-50">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Shipped</CardTitle>
            <Truck className="h-4 w-4 text-purple-600" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold text-purple-700">{stats.shipped}</div>
          </CardContent>
        </Card>

        <Card className="border-green-200 bg-green-50">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Delivered</CardTitle>
            <CheckCircle className="h-4 w-4 text-green-600" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold text-green-700">{stats.delivered}</div>
          </CardContent>
        </Card>

        <Card className="border-emerald-200 bg-emerald-50">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Revenue</CardTitle>
            <DollarSign className="h-4 w-4 text-emerald-600" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold text-emerald-700">PKR {stats.totalRevenue.toFixed(2)}</div>
          </CardContent>
        </Card>
      </div>

      {/* Header */}
      <div className="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4">
        <div>
          <h2 className="text-3xl font-bold tracking-tight">Orders Management</h2>
          <p className="text-muted-foreground">Track and manage customer orders</p>
        </div>
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1">
          <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400 w-4 h-4" />
          <Input
            placeholder="Search by order ID, customer name, or email..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            className="pl-10"
          />
        </div>
      </div>

      {/* Tabs */}
      <Tabs value={activeTab} onValueChange={setActiveTab}>
        <TabsList>
          <TabsTrigger value="all">All ({stats.total})</TabsTrigger>
          <TabsTrigger value="pending" className="text-yellow-700">Pending ({stats.pending})</TabsTrigger>
          <TabsTrigger value="processing" className="text-blue-700">Processing ({stats.processing})</TabsTrigger>
          <TabsTrigger value="shipped" className="text-purple-700">Shipped ({stats.shipped})</TabsTrigger>
          <TabsTrigger value="delivered" className="text-green-700">Delivered ({stats.delivered})</TabsTrigger>
          <TabsTrigger value="cancelled">Cancelled</TabsTrigger>
        </TabsList>

        <TabsContent value={activeTab} className="mt-6">
          <div className="border rounded-lg">
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Order ID</TableHead>
                  <TableHead>Customer</TableHead>
                  <TableHead>Products</TableHead>
                  <TableHead>Total</TableHead>
                  <TableHead>Payment</TableHead>
                  <TableHead>Status</TableHead>
                  <TableHead>Date</TableHead>
                  <TableHead className="text-right">Actions</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {filteredOrders.length === 0 ? (
                  <TableRow>
                    <TableCell colSpan={8} className="text-center py-8 text-muted-foreground">
                      No orders found
                    </TableCell>
                  </TableRow>
                ) : (
                  filteredOrders.map((order) => (
                    <TableRow key={order.id}>
                      <TableCell>
                        <div className="font-medium">{order.orderId}</div>
                        {order.trackingNumber && (
                          <div className="text-xs text-muted-foreground">Track: {order.trackingNumber}</div>
                        )}
                      </TableCell>
                      <TableCell>
                        <div>
                          <div className="font-medium">{order.customer}</div>
                          <div className="text-xs text-muted-foreground">{order.customerEmail}</div>
                        </div>
                      </TableCell>
                      <TableCell>
                        <div className="text-sm">
                          {order.products.length} item{order.products.length !== 1 ? 's' : ''}
                        </div>
                      </TableCell>
                      <TableCell>
                        <div className="font-medium">PKR {order.total.toFixed(2)}</div>
                      </TableCell>
                      <TableCell>{getPaymentStatusBadge(order.paymentStatus)}</TableCell>
                      <TableCell>{getStatusBadge(order.status)}</TableCell>
                      <TableCell>
                        {order.createdAt?.toDate ? 
                          new Date(order.createdAt.toDate()).toLocaleDateString() : 
                          'N/A'}
                      </TableCell>
                      <TableCell className="text-right">
                        <div className="flex justify-end gap-2">
                          <Button
                            variant="ghost"
                            size="sm"
                            onClick={() => {
                              setSelectedOrder(order)
                              setIsViewDialogOpen(true)
                            }}
                          >
                            <Eye className="w-4 h-4" />
                          </Button>
                          <Button
                            variant="ghost"
                            size="sm"
                            onClick={() => openUpdateStatusDialog(order)}
                          >
                            Update
                          </Button>
                        </div>
                      </TableCell>
                    </TableRow>
                  ))
                )}
              </TableBody>
            </Table>
          </div>
        </TabsContent>
      </Tabs>

      {/* View Order Dialog */}
      <Dialog open={isViewDialogOpen} onOpenChange={setIsViewDialogOpen}>
        <DialogContent className="max-w-3xl max-h-[90vh] overflow-y-auto">
          <DialogHeader>
            <DialogTitle>Order Details - {selectedOrder?.orderId}</DialogTitle>
          </DialogHeader>
          
          {selectedOrder && (
            <div className="space-y-6">
              {/* Customer Info */}
              <div>
                <h3 className="font-semibold mb-3">Customer Information</h3>
                <div className="grid grid-cols-2 gap-4 text-sm">
                  <div>
                    <p className="text-muted-foreground">Name</p>
                    <p className="font-medium">{selectedOrder.customer}</p>
                  </div>
                  <div>
                    <p className="text-muted-foreground">Email</p>
                    <p className="font-medium">{selectedOrder.customerEmail}</p>
                  </div>
                  {selectedOrder.customerPhone && (
                    <div>
                      <p className="text-muted-foreground">Phone</p>
                      <p className="font-medium">{selectedOrder.customerPhone}</p>
                    </div>
                  )}
                </div>
              </div>

              {/* Products */}
              <div>
                <h3 className="font-semibold mb-3">Products</h3>
                <div className="space-y-2">
                  {selectedOrder.products.map((product, index) => (
                    <div key={index} className="flex justify-between items-center p-3 border rounded-lg">
                      <div className="flex items-center gap-3">
                        {product.productImage && (
                          <img src={product.productImage} alt={product.productName} className="w-12 h-12 rounded object-cover" />
                        )}
                        <div>
                          <p className="font-medium">{product.productName}</p>
                          <p className="text-sm text-muted-foreground">Quantity: {product.quantity}</p>
                        </div>
                      </div>
                      <div className="text-right">
                        <p className="font-medium">PKR {product.total.toFixed(2)}</p>
                        <p className="text-sm text-muted-foreground">PKR {product.price.toFixed(2)} each</p>
                      </div>
                    </div>
                  ))}
                </div>
              </div>

              {/* Pricing Breakdown */}
              <div>
                <h3 className="font-semibold mb-3">Pricing</h3>
                <div className="space-y-2 text-sm">
                  <div className="flex justify-between">
                    <span className="text-muted-foreground">Subtotal</span>
                    <span>PKR {selectedOrder.subtotal.toFixed(2)}</span>
                  </div>
                  {selectedOrder.discount > 0 && (
                    <div className="flex justify-between text-green-600">
                      <span>Discount</span>
                      <span>-PKR {selectedOrder.discount.toFixed(2)}</span>
                    </div>
                  )}
                  <div className="flex justify-between">
                    <span className="text-muted-foreground">Tax</span>
                    <span>PKR {selectedOrder.tax.toFixed(2)}</span>
                  </div>
                  <div className="flex justify-between">
                    <span className="text-muted-foreground">Shipping</span>
                    <span>PKR {selectedOrder.shippingCost.toFixed(2)}</span>
                  </div>
                  <div className="flex justify-between font-bold text-lg pt-2 border-t">
                    <span>Total</span>
                    <span>PKR {selectedOrder.total.toFixed(2)}</span>
                  </div>
                </div>
              </div>

              {/* Shipping Address */}
              {selectedOrder.shippingAddress && (
                <div>
                  <h3 className="font-semibold mb-3">Shipping Address</h3>
                  <div className="text-sm space-y-1">
                    <p>{selectedOrder.shippingAddress.fullName}</p>
                    <p>{selectedOrder.shippingAddress.addressLine1}</p>
                    {selectedOrder.shippingAddress.addressLine2 && (
                      <p>{selectedOrder.shippingAddress.addressLine2}</p>
                    )}
                    <p>
                      {selectedOrder.shippingAddress.city}, {selectedOrder.shippingAddress.state} {selectedOrder.shippingAddress.postalCode}
                    </p>
                    <p>{selectedOrder.shippingAddress.country}</p>
                    <p className="text-muted-foreground">Phone: {selectedOrder.shippingAddress.phone}</p>
                  </div>
                </div>
              )}

              {/* Order Status */}
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <p className="text-sm text-muted-foreground">Order Status</p>
                  <p className="mt-1">{getStatusBadge(selectedOrder.status)}</p>
                </div>
                <div>
                  <p className="text-sm text-muted-foreground">Payment Status</p>
                  <p className="mt-1">{getPaymentStatusBadge(selectedOrder.paymentStatus)}</p>
                </div>
              </div>

              {/* Notes */}
              {selectedOrder.notes && (
                <div>
                  <h3 className="font-semibold mb-2">Customer Notes</h3>
                  <p className="text-sm text-muted-foreground">{selectedOrder.notes}</p>
                </div>
              )}

              {selectedOrder.adminNotes && (
                <div>
                  <h3 className="font-semibold mb-2">Admin Notes</h3>
                  <p className="text-sm text-muted-foreground">{selectedOrder.adminNotes}</p>
                </div>
              )}
            </div>
          )}
        </DialogContent>
      </Dialog>

      {/* Update Status Dialog */}
      <Dialog open={isUpdateStatusDialogOpen} onOpenChange={setIsUpdateStatusDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Update Order Status</DialogTitle>
            <DialogDescription>Update status for order {selectedOrder?.orderId}</DialogDescription>
          </DialogHeader>
          
          <div className="grid gap-4 py-4">
            <div className="grid gap-2">
              <Label htmlFor="status">Order Status *</Label>
              <Select
                value={statusFormData.status}
                onValueChange={(value: Order['status']) => setStatusFormData({ ...statusFormData, status: value })}
              >
                <SelectTrigger>
                  <SelectValue placeholder="Select status" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="pending">Pending</SelectItem>
                  <SelectItem value="processing">Processing</SelectItem>
                  <SelectItem value="confirmed">Confirmed</SelectItem>
                  <SelectItem value="shipped">Shipped</SelectItem>
                  <SelectItem value="delivered">Delivered</SelectItem>
                  <SelectItem value="cancelled">Cancelled</SelectItem>
                  <SelectItem value="refunded">Refunded</SelectItem>
                </SelectContent>
              </Select>
            </div>

            {(statusFormData.status === "shipped" || statusFormData.status === "delivered") && (
              <div className="grid gap-2">
                <Label htmlFor="trackingNumber">Tracking Number</Label>
                <Input
                  id="trackingNumber"
                  value={statusFormData.trackingNumber}
                  onChange={(e) => setStatusFormData({ ...statusFormData, trackingNumber: e.target.value })}
                  placeholder="Enter tracking number"
                />
              </div>
            )}

            <div className="grid gap-2">
              <Label htmlFor="adminNotes">Admin Notes</Label>
              <Textarea
                id="adminNotes"
                value={statusFormData.adminNotes}
                onChange={(e) => setStatusFormData({ ...statusFormData, adminNotes: e.target.value })}
                placeholder="Add internal notes..."
                rows={3}
              />
            </div>
          </div>

          <DialogFooter>
            <Button variant="outline" onClick={() => { setIsUpdateStatusDialogOpen(false); setSelectedOrder(null); }}>
              Cancel
            </Button>
            <Button onClick={handleUpdateStatus} disabled={submitting}>
              {submitting ? "Updating..." : "Update Status"}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  )
}
