"use client"

import { useState } from "react"
import { Plus, Search, MoreVertical, Edit2, Trash2, CheckCircle, Clock, AlertCircle, Loader2 } from "lucide-react"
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
import { useAppointments, useDoctors, useNutritionists, useCaretakers } from "@/hooks/use-services"

export default function ServiceManagement() {
  const { appointments, loading: appointmentsLoading } = useAppointments()
  const { doctors, loading: doctorsLoading } = useDoctors()
  const { nutritionists, loading: nutritionistsLoading } = useNutritionists()
  const { caretakers, loading: caretakersLoading } = useCaretakers()

  const [searchTerm, setSearchTerm] = useState("")
  const [dialogOpen, setDialogOpen] = useState(false)
  const [activeTab, setActiveTab] = useState("consultations")

  const getStatusColor = (status: string) => {
    switch (status) {
      case "Completed":
      case "Active":
      case "Available":
        return "bg-green-500/20 text-green-500"
      case "Pending":
      case "Busy":
        return "bg-yellow-500/20 text-yellow-500"
      case "In Progress":
        return "bg-blue-500/20 text-blue-500"
      default:
        return "bg-gray-500/20 text-gray-500"
    }
  }

  const getStatusIcon = (status: string) => {
    switch (status) {
      case "Completed":
      case "Active":
        return <CheckCircle className="w-4 h-4" />
      case "In Progress":
        return <Clock className="w-4 h-4" />
      case "Pending":
      case "Busy":
        return <AlertCircle className="w-4 h-4" />
      default:
        return null
    }
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-3xl font-bold text-foreground">Service Management</h1>
        <p className="text-muted-foreground mt-2">Manage consultations, caretakers, and nutritionist services</p>
      </div>

      {/* Service Overview Cards */}
      {appointmentsLoading || caretakersLoading || nutritionistsLoading ? (
        <div className="flex justify-center items-center py-8">
          <Loader2 className="w-8 h-8 animate-spin text-muted-foreground" />
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
          <Card className="bg-card border-border">
            <CardContent className="pt-6">
              <p className="text-sm text-muted-foreground">Total Consultations</p>
              <p className="text-2xl font-bold mt-2 text-blue-500">{appointments.length}</p>
              <p className="text-xs text-muted-foreground mt-1">
                {appointments.filter((c) => c.status === "Completed").length} completed
              </p>
            </CardContent>
          </Card>
          <Card className="bg-card border-border">
            <CardContent className="pt-6">
              <p className="text-sm text-muted-foreground">Active Caretakers</p>
              <p className="text-2xl font-bold mt-2 text-purple-500">{caretakers.length}</p>
              <p className="text-xs text-muted-foreground mt-1">
                {caretakers.filter((c) => c.status === "Available").length} available now
              </p>
            </CardContent>
          </Card>
          <Card className="bg-card border-border">
            <CardContent className="pt-6">
              <p className="text-sm text-muted-foreground">Nutritionists</p>
              <p className="text-2xl font-bold mt-2 text-pink-500">{nutritionists.length}</p>
              <p className="text-xs text-muted-foreground mt-1">All actively serving clients</p>
            </CardContent>
          </Card>
          <Card className="bg-card border-border">
            <CardContent className="pt-6">
              <p className="text-sm text-muted-foreground">Active Bookings</p>
              <p className="text-2xl font-bold mt-2 text-orange-500">
                {caretakers.reduce((sum, c) => sum + c.activeBookings, 0)}
              </p>
              <p className="text-xs text-muted-foreground mt-1">Across all caretakers</p>
            </CardContent>
          </Card>
        </div>
      )}

      {/* Tabs for Different Services */}
      <Card className="bg-card border-border">
        <Tabs defaultValue="consultations" value={activeTab} onValueChange={setActiveTab}>
          <TabsList className="w-full justify-start border-b border-border bg-transparent p-0 rounded-none">
            <TabsTrigger
              value="consultations"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Consultations
            </TabsTrigger>
            <TabsTrigger
              value="caretakers"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Caretakers
            </TabsTrigger>
            <TabsTrigger
              value="nutritionists"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Nutritionists
            </TabsTrigger>
          </TabsList>

          {/* Consultations Tab */}
          <TabsContent value="consultations" className="space-y-4 p-6">
            <div className="flex items-center justify-between">
              <div className="relative flex-1 max-w-xs">
                <Search className="absolute left-3 top-3 w-4 h-4 text-muted-foreground" />
                <input
                  type="text"
                  placeholder="Search consultations..."
                  value={searchTerm}
                  onChange={(e) => setSearchTerm(e.target.value)}
                  className="w-full pl-10 pr-4 py-2 bg-background border border-border rounded-lg text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                />
              </div>
              <Dialog open={dialogOpen} onOpenChange={setDialogOpen}>
                <DialogTrigger asChild>
                  <Button className="gap-2 ml-4">
                    <Plus className="w-4 h-4" />
                    Schedule Consultation
                  </Button>
                </DialogTrigger>
                <DialogContent className="bg-card border-border">
                  <DialogHeader>
                    <DialogTitle>Schedule New Consultation</DialogTitle>
                    <DialogDescription>Add a new doctor-patient consultation</DialogDescription>
                  </DialogHeader>
                  <div className="space-y-4 py-4">
                    <div>
                      <label className="text-sm font-medium text-foreground">Patient</label>
                      <input
                        type="text"
                        placeholder="Patient name"
                        className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                      />
                    </div>
                    <div>
                      <label className="text-sm font-medium text-foreground">Doctor</label>
                      <select className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground focus:outline-none focus:ring-2 focus:ring-accent">
                        <option>Dr. Fatima Ahmed</option>
                        <option>Dr. Sarah Wilson</option>
                        <option>Dr. Sara Khan</option>
                      </select>
                    </div>
                    <div>
                      <label className="text-sm font-medium text-foreground">Type</label>
                      <select className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground focus:outline-none focus:ring-2 focus:ring-accent">
                        <option>Post-Natal Checkup</option>
                        <option>Mental Health Consultation</option>
                        <option>Breastfeeding Support</option>
                        <option>Emergency Consultation</option>
                      </select>
                    </div>
                    <div>
                      <label className="text-sm font-medium text-foreground">Date & Time</label>
                      <input
                        type="datetime-local"
                        className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                      />
                    </div>
                    <div className="flex gap-2 pt-4">
                      <Button variant="outline" onClick={() => setDialogOpen(false)}>
                        Cancel
                      </Button>
                      <Button onClick={() => setDialogOpen(false)}>Schedule</Button>
                    </div>
                  </div>
                </DialogContent>
              </Dialog>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-border bg-muted/50">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Patient</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Doctor</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Type</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Date</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Status</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Fee</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {appointments.length === 0 ? (
                    <tr>
                      <td colSpan={7} className="px-6 py-8 text-center text-muted-foreground">
                        No consultations found
                      </td>
                    </tr>
                  ) : (
                    appointments.map((consultation) => (
                      <tr key={consultation.id} className="border-b border-border hover:bg-muted/50 transition-colors">
                        <td className="px-6 py-3 text-sm text-foreground">{consultation.patient}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{consultation.doctor}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{consultation.type}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{consultation.date}</td>
                        <td className="px-6 py-3 text-sm">
                          <div
                            className={`px-3 py-1 rounded-full text-xs font-medium flex items-center gap-1 w-fit ${getStatusColor(consultation.status)}`}
                          >
                            {getStatusIcon(consultation.status)}
                            {consultation.status}
                          </div>
                        </td>
                        <td className="px-6 py-3 text-sm text-foreground font-medium">{consultation.fee}</td>
                        <td className="px-6 py-3 text-sm">
                          <DropdownMenu>
                            <DropdownMenuTrigger asChild>
                              <Button variant="ghost" size="sm">
                                <MoreVertical className="w-4 h-4" />
                              </Button>
                            </DropdownMenuTrigger>
                            <DropdownMenuContent align="end" className="bg-card border-border">
                              <DropdownMenuItem className="text-foreground">
                                <Edit2 className="w-4 h-4 mr-2" />
                                Edit
                              </DropdownMenuItem>
                              <DropdownMenuItem className="text-destructive">
                                <Trash2 className="w-4 h-4 mr-2" />
                                Delete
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

          {/* Caretakers Tab */}
          <TabsContent value="caretakers" className="space-y-4 p-6">
            <div className="grid gap-4">
              {caretakers.map((caretaker) => (
                <Card key={caretaker.id} className="bg-background border-border">
                  <CardContent className="pt-6">
                    <div className="flex items-start justify-between">
                      <div className="flex-1">
                        <p className="text-lg font-semibold text-foreground">{caretaker.name}</p>
                        <p className="text-sm text-muted-foreground mt-1">{caretaker.specialization}</p>
                        <div className="flex items-center gap-4 mt-3">
                          <div>
                            <p className="text-xs text-muted-foreground">Rating</p>
                            <p className="text-sm font-semibold text-yellow-500">
                              ★ {caretaker.rating} ({caretaker.reviews} reviews)
                            </p>
                          </div>
                          <div>
                            <p className="text-xs text-muted-foreground">Hourly Rate</p>
                            <p className="text-sm font-semibold text-foreground">{caretaker.hourlyRate}</p>
                          </div>
                          <div>
                            <p className="text-xs text-muted-foreground">Active Bookings</p>
                            <p className="text-sm font-semibold text-blue-500">{caretaker.activeBookings}</p>
                          </div>
                        </div>
                      </div>
                      <div className="text-right">
                        <div
                          className={`px-3 py-1 rounded-full text-xs font-medium flex items-center gap-1 ${getStatusColor(caretaker.status)}`}
                        >
                          {getStatusIcon(caretaker.status)}
                          {caretaker.status}
                        </div>
                        <Button variant="outline" size="sm" className="mt-3 bg-transparent">
                          View Profile
                        </Button>
                      </div>
                    </div>
                  </CardContent>
                </Card>
              ))}
            </div>
          </TabsContent>

          {/* Nutritionists Tab */}
          <TabsContent value="nutritionists" className="space-y-4 p-6">
            <div className="grid gap-4">
              {nutritionists.map((nutritionist) => (
                <Card key={nutritionist.id} className="bg-background border-border">
                  <CardContent className="pt-6">
                    <div className="flex items-start justify-between">
                      <div className="flex-1">
                        <p className="text-lg font-semibold text-foreground">{nutritionist.name}</p>
                        <p className="text-sm text-muted-foreground mt-1">{nutritionist.specialization}</p>
                        <div className="flex items-center gap-4 mt-3">
                          <div>
                            <p className="text-xs text-muted-foreground">Rating</p>
                            <p className="text-sm font-semibold text-yellow-500">
                              ★ {nutritionist.rating} ({nutritionist.reviews} reviews)
                            </p>
                          </div>
                          <div>
                            <p className="text-xs text-muted-foreground">Consultation Fee</p>
                            <p className="text-sm font-semibold text-foreground">{nutritionist.consultationFee}</p>
                          </div>
                          <div>
                            <p className="text-xs text-muted-foreground">Monthly Clients</p>
                            <p className="text-sm font-semibold text-pink-500">{nutritionist.monthlyClients}</p>
                          </div>
                        </div>
                      </div>
                      <div className="text-right">
                        <div
                          className={`px-3 py-1 rounded-full text-xs font-medium flex items-center gap-1 ${getStatusColor(nutritionist.status)}`}
                        >
                          {getStatusIcon(nutritionist.status)}
                          {nutritionist.status}
                        </div>
                        <Button variant="outline" size="sm" className="mt-3 bg-transparent">
                          View Profile
                        </Button>
                      </div>
                    </div>
                  </CardContent>
                </Card>
              ))}
            </div>
          </TabsContent>
        </Tabs>
      </Card>
    </div>
  )
}
