"use client"

import { useState } from "react"
import { Plus, Search, MoreVertical, Edit2, Trash2, Lock, Unlock } from "lucide-react"
import { Button } from "@/components/ui/button"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog"
import { DropdownMenu, DropdownMenuContent, DropdownMenuTrigger, DropdownMenuItem } from "@/components/ui/dropdown-menu"

export default function UserManagement() {
  const [users, setUsers] = useState([
    {
      id: 1,
      name: "Dr. Fatima Ahmed",
      email: "dr.fatima@pbmc.com",
      role: "Doctor",
      status: "Active",
      joinDate: "2024-01-15",
    },
    {
      id: 2,
      name: "Amina Hassan",
      email: "amina.hassan@pbmc.com",
      role: "Mother",
      status: "Active",
      joinDate: "2024-02-20",
    },
    {
      id: 3,
      name: "Mohammed Ibrahim",
      email: "m.ibrahim@pbmc.com",
      role: "Caretaker",
      status: "Active",
      joinDate: "2024-01-10",
    },
    {
      id: 4,
      name: "Dr. Sarah Wilson",
      email: "dr.sarah@pbmc.com",
      role: "Nutritionist",
      status: "Inactive",
      joinDate: "2023-12-01",
    },
    {
      id: 5,
      name: "Hassan Ahmed",
      email: "hassan.ahmed@pbmc.com",
      role: "Vendor",
      status: "Active",
      joinDate: "2024-03-05",
    },
  ])

  const [searchTerm, setSearchTerm] = useState("")
  const [selectedUser, setSelectedUser] = useState<(typeof users)[0] | null>(null)
  const [dialogOpen, setDialogOpen] = useState(false)
  const [isCreating, setIsCreating] = useState(false)

  const roles = ["Mother", "Doctor", "Caretaker", "Nutritionist", "Vendor", "Admin"]

  const filteredUsers = users.filter(
    (user) =>
      user.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
      user.email.toLowerCase().includes(searchTerm.toLowerCase()) ||
      user.role.toLowerCase().includes(searchTerm.toLowerCase()),
  )

  const handleDeleteUser = (id: number) => {
    setUsers(users.filter((user) => user.id !== id))
  }

  const handleStatusToggle = (id: number) => {
    setUsers(
      users.map((user) =>
        user.id === id ? { ...user, status: user.status === "Active" ? "Inactive" : "Active" } : user,
      ),
    )
  }

  const handleEditUser = (user: (typeof users)[0]) => {
    setSelectedUser(user)
    setIsCreating(false)
    setDialogOpen(true)
  }

  const handleCreateUser = () => {
    setSelectedUser(null)
    setIsCreating(true)
    setDialogOpen(true)
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-3xl font-bold text-foreground">User Management</h1>
        <p className="text-muted-foreground mt-2">Manage users, roles, and permissions</p>
      </div>

      {/* Role Overview Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-5 gap-4">
        {[
          { label: "Total Users", count: users.length, color: "bg-blue-500/10 text-blue-500" },
          {
            label: "Active",
            count: users.filter((u) => u.status === "Active").length,
            color: "bg-green-500/10 text-green-500",
          },
          {
            label: "Doctors",
            count: users.filter((u) => u.role === "Doctor").length,
            color: "bg-purple-500/10 text-purple-500",
          },
          {
            label: "Caretakers",
            count: users.filter((u) => u.role === "Caretaker").length,
            color: "bg-pink-500/10 text-pink-500",
          },
          {
            label: "Vendors",
            count: users.filter((u) => u.role === "Vendor").length,
            color: "bg-orange-500/10 text-orange-500",
          },
        ].map((stat) => (
          <Card key={stat.label} className="bg-card border-border">
            <CardContent className="pt-6">
              <p className="text-sm text-muted-foreground">{stat.label}</p>
              <p className={`text-2xl font-bold mt-2 ${stat.color}`}>{stat.count}</p>
            </CardContent>
          </Card>
        ))}
      </div>

      {/* Users Table */}
      <Card className="bg-card border-border">
        <CardHeader className="border-b border-border">
          <div className="flex items-center justify-between">
            <div>
              <CardTitle>All Users</CardTitle>
              <CardDescription>Manage and monitor all system users</CardDescription>
            </div>
            <Dialog open={dialogOpen} onOpenChange={setDialogOpen}>
              <DialogTrigger asChild>
                <Button onClick={handleCreateUser} className="gap-2">
                  <Plus className="w-4 h-4" />
                  Add User
                </Button>
              </DialogTrigger>
              <DialogContent className="bg-card border-border">
                <DialogHeader>
                  <DialogTitle>{isCreating ? "Create New User" : "Edit User"}</DialogTitle>
                  <DialogDescription>
                    {isCreating ? "Add a new user to the system" : "Update user details and permissions"}
                  </DialogDescription>
                </DialogHeader>
                <div className="space-y-4 py-4">
                  <div>
                    <label className="text-sm font-medium text-foreground">Name</label>
                    <input
                      type="text"
                      placeholder="Full name"
                      defaultValue={selectedUser?.name || ""}
                      className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                    />
                  </div>
                  <div>
                    <label className="text-sm font-medium text-foreground">Email</label>
                    <input
                      type="email"
                      placeholder="user@pbmc.com"
                      defaultValue={selectedUser?.email || ""}
                      className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                    />
                  </div>
                  <div>
                    <label className="text-sm font-medium text-foreground">Role</label>
                    <select
                      defaultValue={selectedUser?.role || "Mother"}
                      className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                    >
                      {roles.map((role) => (
                        <option key={role} value={role}>
                          {role}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="flex gap-2 pt-4">
                    <Button variant="outline" onClick={() => setDialogOpen(false)}>
                      Cancel
                    </Button>
                    <Button onClick={() => setDialogOpen(false)}>{isCreating ? "Create User" : "Save Changes"}</Button>
                  </div>
                </div>
              </DialogContent>
            </Dialog>
          </div>
        </CardHeader>
        <CardContent className="p-0">
          {/* Search Bar */}
          <div className="p-6 border-b border-border">
            <div className="relative">
              <Search className="absolute left-3 top-3 w-4 h-4 text-muted-foreground" />
              <input
                type="text"
                placeholder="Search by name, email, or role..."
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="w-full pl-10 pr-4 py-2 bg-background border border-border rounded-lg text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
              />
            </div>
          </div>

          {/* Table */}
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="border-b border-border bg-muted/50">
                  <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Name</th>
                  <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Email</th>
                  <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Role</th>
                  <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Status</th>
                  <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Join Date</th>
                  <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Actions</th>
                </tr>
              </thead>
              <tbody>
                {filteredUsers.map((user) => (
                  <tr key={user.id} className="border-b border-border hover:bg-muted/50 transition-colors">
                    <td className="px-6 py-3 text-sm text-foreground">{user.name}</td>
                    <td className="px-6 py-3 text-sm text-muted-foreground">{user.email}</td>
                    <td className="px-6 py-3 text-sm">
                      <span className="px-3 py-1 rounded-full text-xs font-medium bg-accent/20 text-accent-foreground">
                        {user.role}
                      </span>
                    </td>
                    <td className="px-6 py-3 text-sm">
                      <span
                        className={`px-3 py-1 rounded-full text-xs font-medium ${
                          user.status === "Active" ? "bg-green-500/20 text-green-500" : "bg-red-500/20 text-red-500"
                        }`}
                      >
                        {user.status}
                      </span>
                    </td>
                    <td className="px-6 py-3 text-sm text-muted-foreground">{user.joinDate}</td>
                    <td className="px-6 py-3 text-sm">
                      <DropdownMenu>
                        <DropdownMenuTrigger asChild>
                          <Button variant="ghost" size="sm">
                            <MoreVertical className="w-4 h-4" />
                          </Button>
                        </DropdownMenuTrigger>
                        <DropdownMenuContent align="end" className="bg-card border-border">
                          <DropdownMenuItem onClick={() => handleEditUser(user)} className="text-foreground">
                            <Edit2 className="w-4 h-4 mr-2" />
                            Edit
                          </DropdownMenuItem>
                          <DropdownMenuItem onClick={() => handleStatusToggle(user.id)} className="text-foreground">
                            {user.status === "Active" ? (
                              <>
                                <Lock className="w-4 h-4 mr-2" />
                                Deactivate
                              </>
                            ) : (
                              <>
                                <Unlock className="w-4 h-4 mr-2" />
                                Activate
                              </>
                            )}
                          </DropdownMenuItem>
                          <DropdownMenuItem onClick={() => handleDeleteUser(user.id)} className="text-destructive">
                            <Trash2 className="w-4 h-4 mr-2" />
                            Delete
                          </DropdownMenuItem>
                        </DropdownMenuContent>
                      </DropdownMenu>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </CardContent>
      </Card>

      {/* Role Management Section */}
      <Card className="bg-card border-border">
        <CardHeader>
          <CardTitle>Role Configuration</CardTitle>
          <CardDescription>Define permissions for each user role</CardDescription>
        </CardHeader>
        <CardContent>
          <div className="space-y-4">
            {roles.map((role) => (
              <div key={role} className="flex items-center justify-between p-4 border border-border rounded-lg">
                <div>
                  <p className="font-medium text-foreground">{role}</p>
                  <p className="text-sm text-muted-foreground">
                    {role === "Admin"
                      ? "Full system access"
                      : role === "Doctor"
                        ? "Manage consultations and medical records"
                        : role === "Caretaker"
                          ? "Provide caregiving services"
                          : "Standard user access"}
                  </p>
                </div>
                <Button variant="outline" size="sm">
                  Configure
                </Button>
              </div>
            ))}
          </div>
        </CardContent>
      </Card>
    </div>
  )
}
