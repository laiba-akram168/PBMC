"use client"

import { useState, useEffect } from "react"
import { collection, addDoc, updateDoc, deleteDoc, doc, Timestamp, query, orderBy, onSnapshot } from "firebase/firestore"
import { db } from "@/lib/firebase"
import { Category } from "@/lib/types"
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
import { Plus, Search, Edit2, Trash2, FolderOpen } from "lucide-react"
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card"

// Predefined postpartum categories with icons
const POSTPARTUM_CATEGORIES = [
  { name: "Postpartum Recovery", icon: "🩺", description: "Products for physical recovery after childbirth" },
  { name: "Breastfeeding Support", icon: "🤱", description: "Nursing pillows, breast pumps, and lactation products" },
  { name: "Nutrition & Supplements", icon: "💊", description: "Vitamins, minerals, and nutritional support" },
  { name: "Mental Health", icon: "🧠", description: "Products supporting emotional and mental wellness" },
  { name: "Baby Care Essentials", icon: "👶", description: "Essential items for newborn care" },
  { name: "Clothing & Comfort", icon: "👗", description: "Comfortable postpartum clothing and accessories" },
  { name: "Hygiene & Personal Care", icon: "🧴", description: "Personal care products for postpartum mothers" },
  { name: "Sleep & Rest", icon: "😴", description: "Products promoting better sleep and rest" },
  { name: "Exercise & Fitness", icon: "🏃‍♀️", description: "Safe postpartum exercise equipment and guides" },
  { name: "Wellness Bundles", icon: "🎁", description: "Curated product bundles for complete care" }
]

export default function CategoriesTable() {
  const [categories, setCategories] = useState<Category[]>([])
  const [loading, setLoading] = useState(true)
  const [searchTerm, setSearchTerm] = useState("")
  const [selectedCategory, setSelectedCategory] = useState<Category | null>(null)
  const [isAddDialogOpen, setIsAddDialogOpen] = useState(false)
  const [isEditDialogOpen, setIsEditDialogOpen] = useState(false)
  const [isDeleteDialogOpen, setIsDeleteDialogOpen] = useState(false)
  const [submitting, setSubmitting] = useState(false)
  const [showSuggestions, setShowSuggestions] = useState(false)

  // Form state
  const [formData, setFormData] = useState({
    name: "",
    description: "",
    slug: "",
    icon: "",
    imageUrl: "",
    status: "active" as Category['status'],
    order: ""
  })

  // Real-time categories listener
  useEffect(() => {
    const q = query(collection(db, "Categories"), orderBy("order", "asc"))
    const unsubscribe = onSnapshot(q, (snapshot) => {
      const categoriesData: Category[] = []
      snapshot.forEach((doc) => {
        const data = doc.data()
        categoriesData.push({
          id: doc.id,
          name: data.name || "",
          description: data.description,
          slug: data.slug || "",
          icon: data.icon,
          imageUrl: data.imageUrl,
          parentId: data.parentId,
          productCount: data.productCount || 0,
          status: data.status || "active",
          order: data.order || 0,
          createdAt: data.createdAt,
          updatedAt: data.updatedAt
        })
      })
      setCategories(categoriesData)
      setLoading(false)
    })

    return () => unsubscribe()
  }, [])

  const filteredCategories = categories.filter(category => 
    category.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
    category.description?.toLowerCase().includes(searchTerm.toLowerCase())
  )

  const stats = {
    total: categories.length,
    active: categories.filter(c => c.status === "active").length,
    totalProducts: categories.reduce((sum, c) => sum + c.productCount, 0)
  }

  const handleAddCategory = async () => {
    if (!formData.name) {
      alert("Please enter a category name")
      return
    }

    setSubmitting(true)
    try {
      const slug = formData.slug || formData.name.toLowerCase().replace(/\s+/g, '-').replace(/[^\w-]/g, '')
      const nextOrder = categories.length > 0 ? Math.max(...categories.map(c => c.order)) + 1 : 1

      await addDoc(collection(db, "Categories"), {
        name: formData.name,
        description: formData.description || "",
        slug: slug,
        icon: formData.icon || "📦",
        imageUrl: formData.imageUrl || "",
        productCount: 0,
        status: formData.status,
        order: formData.order ? parseInt(formData.order) : nextOrder,
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now()
      })

      setIsAddDialogOpen(false)
      resetForm()
    } catch (error) {
      console.error("Error adding category:", error)
      alert("Failed to add category")
    } finally {
      setSubmitting(false)
    }
  }

  const handleEditCategory = async () => {
    if (!selectedCategory || !formData.name) {
      alert("Please enter a category name")
      return
    }

    setSubmitting(true)
    try {
      const slug = formData.slug || formData.name.toLowerCase().replace(/\s+/g, '-').replace(/[^\w-]/g, '')
      const categoryRef = doc(db, "Categories", selectedCategory.id)

      await updateDoc(categoryRef, {
        name: formData.name,
        description: formData.description,
        slug: slug,
        icon: formData.icon || "📦",
        imageUrl: formData.imageUrl,
        status: formData.status,
        order: formData.order ? parseInt(formData.order) : selectedCategory.order,
        updatedAt: Timestamp.now()
      })

      setIsEditDialogOpen(false)
      setSelectedCategory(null)
      resetForm()
    } catch (error) {
      console.error("Error updating category:", error)
      alert("Failed to update category")
    } finally {
      setSubmitting(false)
    }
  }

  const handleDeleteCategory = async () => {
    if (!selectedCategory) return

    if (selectedCategory.productCount > 0) {
      alert("Cannot delete category with products. Please reassign or delete products first.")
      return
    }

    setSubmitting(true)
    try {
      await deleteDoc(doc(db, "Categories", selectedCategory.id))
      setIsDeleteDialogOpen(false)
      setSelectedCategory(null)
    } catch (error) {
      console.error("Error deleting category:", error)
      alert("Failed to delete category")
    } finally {
      setSubmitting(false)
    }
  }

  const resetForm = () => {
    setFormData({
      name: "",
      description: "",
      slug: "",
      icon: "",
      imageUrl: "",
      status: "active",
      order: ""
    })
  }

  const openEditDialog = (category: Category) => {
    setSelectedCategory(category)
    setFormData({
      name: category.name,
      description: category.description || "",
      slug: category.slug,
      icon: category.icon || "",
      imageUrl: category.imageUrl || "",
      status: category.status,
      order: category.order.toString()
    })
    setIsEditDialogOpen(true)
  }

  const selectSuggestedCategory = (suggested: typeof POSTPARTUM_CATEGORIES[0]) => {
    setFormData({
      ...formData,
      name: suggested.name,
      description: suggested.description,
      icon: suggested.icon,
      slug: suggested.name.toLowerCase().replace(/\s+/g, '-').replace(/[^\w-]/g, '')
    })
    setShowSuggestions(false)
  }

  const getStatusBadge = (status: Category['status']) => {
    if (status === "active") {
      return <Badge variant="default" className="bg-green-500/20 text-green-700">Active</Badge>
    }
    return <Badge variant="secondary">Inactive</Badge>
  }

  if (loading) {
    return <div className="flex items-center justify-center p-8">Loading categories...</div>
  }

  return (
    <div className="space-y-6">
      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Total Categories</CardTitle>
            <FolderOpen className="h-4 w-4 text-muted-foreground" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold">{stats.total}</div>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Active Categories</CardTitle>
            <FolderOpen className="h-4 w-4 text-green-600" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold">{stats.active}</div>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-sm font-medium">Total Products</CardTitle>
            <FolderOpen className="h-4 w-4 text-blue-600" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold">{stats.totalProducts}</div>
          </CardContent>
        </Card>
      </div>

      {/* Header */}
      <div className="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4">
        <div>
          <h2 className="text-3xl font-bold tracking-tight">Categories Management</h2>
          <p className="text-muted-foreground">Organize your postpartum products by categories</p>
        </div>
        <Button onClick={() => { setIsAddDialogOpen(true); setShowSuggestions(true); }} className="gap-2">
          <Plus className="w-4 h-4" />
          Add Category
        </Button>
      </div>

      {/* Search */}
      <div className="flex items-center gap-4">
        <div className="relative flex-1">
          <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400 w-4 h-4" />
          <Input
            placeholder="Search categories..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            className="pl-10"
          />
        </div>
      </div>

      {/* Table */}
      <div className="border rounded-lg">
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Order</TableHead>
              <TableHead>Category</TableHead>
              <TableHead>Description</TableHead>
              <TableHead>Products</TableHead>
              <TableHead>Status</TableHead>
              <TableHead className="text-right">Actions</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {filteredCategories.length === 0 ? (
              <TableRow>
                <TableCell colSpan={6} className="text-center py-8 text-muted-foreground">
                  No categories found. Add your first category!
                </TableCell>
              </TableRow>
            ) : (
              filteredCategories.map((category) => (
                <TableRow key={category.id}>
                  <TableCell>
                    <div className="font-medium">#{category.order}</div>
                  </TableCell>
                  <TableCell>
                    <div className="flex items-center gap-2">
                      <span className="text-2xl">{category.icon}</span>
                      <span className="font-medium">{category.name}</span>
                    </div>
                  </TableCell>
                  <TableCell className="max-w-md">
                    <div className="text-sm text-muted-foreground truncate">
                      {category.description || "No description"}
                    </div>
                  </TableCell>
                  <TableCell>
                    <Badge variant="secondary">{category.productCount}</Badge>
                  </TableCell>
                  <TableCell>{getStatusBadge(category.status)}</TableCell>
                  <TableCell className="text-right">
                    <div className="flex justify-end gap-2">
                      <Button
                        variant="ghost"
                        size="sm"
                        onClick={() => openEditDialog(category)}
                      >
                        <Edit2 className="w-4 h-4" />
                      </Button>
                      <Button
                        variant="ghost"
                        size="sm"
                        onClick={() => {
                          setSelectedCategory(category)
                          setIsDeleteDialogOpen(true)
                        }}
                        className="text-red-600 hover:text-red-700"
                        disabled={category.productCount > 0}
                      >
                        <Trash2 className="w-4 h-4" />
                      </Button>
                    </div>
                  </TableCell>
                </TableRow>
              ))
            )}
          </TableBody>
        </Table>
      </div>

      {/* Add Category Dialog */}
      <Dialog open={isAddDialogOpen} onOpenChange={(open) => { setIsAddDialogOpen(open); if (!open) { resetForm(); setShowSuggestions(false); } }}>
        <DialogContent className="max-w-2xl max-h-[90vh] overflow-y-auto">
          <DialogHeader>
            <DialogTitle>Add New Category</DialogTitle>
            <DialogDescription>Create a new category for your products</DialogDescription>
          </DialogHeader>
          
          {showSuggestions && (
            <div className="mb-4">
              <Label className="mb-2">Suggested Postpartum Categories</Label>
              <div className="grid grid-cols-2 gap-2 mt-2">
                {POSTPARTUM_CATEGORIES.map((cat, index) => (
                  <Button
                    key={index}
                    variant="outline"
                    className="justify-start h-auto py-3"
                    onClick={() => selectSuggestedCategory(cat)}
                  >
                    <div className="flex items-start gap-2">
                      <span className="text-2xl">{cat.icon}</span>
                      <div className="text-left">
                        <div className="font-medium text-sm">{cat.name}</div>
                        <div className="text-xs text-muted-foreground">{cat.description}</div>
                      </div>
                    </div>
                  </Button>
                ))}
              </div>
              <div className="mt-4 pt-4 border-t">
                <p className="text-sm text-muted-foreground mb-2">Or create your own custom category:</p>
              </div>
            </div>
          )}
          
          <div className="grid gap-4 py-4">
            <div className="grid gap-2">
              <Label htmlFor="name">Category Name *</Label>
              <Input
                id="name"
                value={formData.name}
                onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                placeholder="E.g., Postpartum Recovery"
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="description">Description</Label>
              <Textarea
                id="description"
                value={formData.description}
                onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                placeholder="Category description..."
                rows={3}
              />
            </div>

            <div className="grid grid-cols-2 gap-4">
              <div className="grid gap-2">
                <Label htmlFor="icon">Icon/Emoji</Label>
                <Input
                  id="icon"
                  value={formData.icon}
                  onChange={(e) => setFormData({ ...formData, icon: e.target.value })}
                  placeholder="🩺"
                  maxLength={4}
                />
              </div>

              <div className="grid gap-2">
                <Label htmlFor="order">Display Order</Label>
                <Input
                  id="order"
                  type="number"
                  value={formData.order}
                  onChange={(e) => setFormData({ ...formData, order: e.target.value })}
                  placeholder="Auto-assigned if empty"
                />
              </div>
            </div>

            <div className="grid gap-2">
              <Label htmlFor="slug">URL Slug</Label>
              <Input
                id="slug"
                value={formData.slug}
                onChange={(e) => setFormData({ ...formData, slug: e.target.value })}
                placeholder="postpartum-recovery (auto-generated if empty)"
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="imageUrl">Image URL (Optional)</Label>
              <Input
                id="imageUrl"
                value={formData.imageUrl}
                onChange={(e) => setFormData({ ...formData, imageUrl: e.target.value })}
                placeholder="https://..."
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="status">Status</Label>
              <Select
                value={formData.status}
                onValueChange={(value: Category['status']) => setFormData({ ...formData, status: value })}
              >
                <SelectTrigger>
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="active">Active</SelectItem>
                  <SelectItem value="inactive">Inactive</SelectItem>
                </SelectContent>
              </Select>
            </div>
          </div>

          <DialogFooter>
            <Button variant="outline" onClick={() => { setIsAddDialogOpen(false); resetForm(); setShowSuggestions(false); }}>
              Cancel
            </Button>
            <Button onClick={handleAddCategory} disabled={submitting}>
              {submitting ? "Adding..." : "Add Category"}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Edit Category Dialog */}
      <Dialog open={isEditDialogOpen} onOpenChange={setIsEditDialogOpen}>
        <DialogContent className="max-w-2xl">
          <DialogHeader>
            <DialogTitle>Edit Category</DialogTitle>
            <DialogDescription>Update category information</DialogDescription>
          </DialogHeader>
          
          <div className="grid gap-4 py-4">
            <div className="grid gap-2">
              <Label htmlFor="edit-name">Category Name *</Label>
              <Input
                id="edit-name"
                value={formData.name}
                onChange={(e) => setFormData({ ...formData, name: e.target.value })}
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="edit-description">Description</Label>
              <Textarea
                id="edit-description"
                value={formData.description}
                onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                rows={3}
              />
            </div>

            <div className="grid grid-cols-2 gap-4">
              <div className="grid gap-2">
                <Label htmlFor="edit-icon">Icon/Emoji</Label>
                <Input
                  id="edit-icon"
                  value={formData.icon}
                  onChange={(e) => setFormData({ ...formData, icon: e.target.value })}
                  maxLength={4}
                />
              </div>

              <div className="grid gap-2">
                <Label htmlFor="edit-order">Display Order</Label>
                <Input
                  id="edit-order"
                  type="number"
                  value={formData.order}
                  onChange={(e) => setFormData({ ...formData, order: e.target.value })}
                />
              </div>
            </div>

            <div className="grid gap-2">
              <Label htmlFor="edit-slug">URL Slug</Label>
              <Input
                id="edit-slug"
                value={formData.slug}
                onChange={(e) => setFormData({ ...formData, slug: e.target.value })}
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="edit-imageUrl">Image URL</Label>
              <Input
                id="edit-imageUrl"
                value={formData.imageUrl}
                onChange={(e) => setFormData({ ...formData, imageUrl: e.target.value })}
              />
            </div>

            <div className="grid gap-2">
              <Label htmlFor="edit-status">Status</Label>
              <Select
                value={formData.status}
                onValueChange={(value: Category['status']) => setFormData({ ...formData, status: value })}
              >
                <SelectTrigger>
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="active">Active</SelectItem>
                  <SelectItem value="inactive">Inactive</SelectItem>
                </SelectContent>
              </Select>
            </div>
          </div>

          <DialogFooter>
            <Button variant="outline" onClick={() => { setIsEditDialogOpen(false); setSelectedCategory(null); resetForm(); }}>
              Cancel
            </Button>
            <Button onClick={handleEditCategory} disabled={submitting}>
              {submitting ? "Saving..." : "Save Changes"}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Delete Confirmation Dialog */}
      <Dialog open={isDeleteDialogOpen} onOpenChange={setIsDeleteDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Delete Category</DialogTitle>
            <DialogDescription>
              Are you sure you want to delete "{selectedCategory?.name}"? 
              {selectedCategory && selectedCategory.productCount > 0 && (
                <span className="text-red-600 font-medium">
                  {" "}This category has {selectedCategory.productCount} product(s) and cannot be deleted.
                </span>
              )}
            </DialogDescription>
          </DialogHeader>
          <DialogFooter>
            <Button variant="outline" onClick={() => { setIsDeleteDialogOpen(false); setSelectedCategory(null); }}>
              Cancel
            </Button>
            <Button 
              variant="destructive" 
              onClick={handleDeleteCategory} 
              disabled={submitting || (selectedCategory?.productCount || 0) > 0}
            >
              {submitting ? "Deleting..." : "Delete"}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  )
}
