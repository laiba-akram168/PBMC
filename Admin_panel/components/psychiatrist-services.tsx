'use client'

import { useState, useEffect } from 'react'
import {
  collection,
  query,
  where,
  onSnapshot,
  orderBy,
} from 'firebase/firestore'
import { db } from '@/lib/firebase'
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table'
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Input } from '@/components/ui/input'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import { Button } from '@/components/ui/button'
import { Search, Eye, Clock, CheckCircle, AlertCircle, Loader2 } from 'lucide-react'
import { toast } from '@/hooks/use-toast'

interface PsychiatristService {
  id: string
  doctorId: string
  doctorName: string
  serviceType: string // "Virtual Therapy - PPD"
  description: string
  duration: number // in minutes
  fee: number
  status: string
  condition: string // "PPD" - Postpartum Depression
  therapyType: string // "virtual"
  createdAt: any
  slots: {
    day: string
    times: string[]
  }[]
}

export default function PsychiatristServices() {
  const [services, setServices] = useState<PsychiatristService[]>([])
  const [filteredServices, setFilteredServices] = useState<PsychiatristService[]>([])
  const [loading, setLoading] = useState(true)
  const [searchTerm, setSearchTerm] = useState('')
  const [selectedService, setSelectedService] = useState<PsychiatristService | null>(null)
  const [viewDialogOpen, setViewDialogOpen] = useState(false)

  useEffect(() => {
    // Fetch PPD virtual therapy services only
    const q = query(
      collection(db, 'psychiatrist-services'),
      where('condition', '==', 'PPD'),
      where('therapyType', '==', 'virtual'),
      orderBy('createdAt', 'desc')
    )

    const unsubscribe = onSnapshot(
      q,
      (snapshot) => {
        const servicesData = snapshot.docs.map((doc) => ({
          ...doc.data(),
          id: doc.id,
        })) as PsychiatristService[]
        setServices(servicesData)
        setFilteredServices(servicesData)
        setLoading(false)
      },
      (error) => {
        console.error('Error fetching psychiatrist services:', error)
        toast({
          title: 'Error',
          description: 'Failed to fetch PPD virtual therapy services',
          variant: 'destructive',
        })
        setLoading(false)
      }
    )

    return () => unsubscribe()
  }, [])

  // Handle search
  useEffect(() => {
    const filtered = services.filter((service) => {
      const searchLower = searchTerm.toLowerCase()
      return (
        service.doctorName.toLowerCase().includes(searchLower) ||
        service.serviceType.toLowerCase().includes(searchLower) ||
        service.description.toLowerCase().includes(searchLower)
      )
    })
    setFilteredServices(filtered)
  }, [searchTerm, services])

  const getStatusColor = (status: string) => {
    switch (status?.toLowerCase()) {
      case 'active':
        return 'bg-green-500/20 text-green-500'
      case 'inactive':
        return 'bg-red-500/20 text-red-500'
      case 'pending':
        return 'bg-yellow-500/20 text-yellow-500'
      default:
        return 'bg-gray-500/20 text-gray-500'
    }
  }

  const getStatusIcon = (status: string) => {
    switch (status?.toLowerCase()) {
      case 'active':
        return <CheckCircle className="w-4 h-4" />
      case 'pending':
        return <Clock className="w-4 h-4" />
      case 'inactive':
        return <AlertCircle className="w-4 h-4" />
      default:
        return null
    }
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-3xl font-bold text-foreground">PPD Virtual Therapy Services</h1>
        <p className="text-muted-foreground mt-2">Manage and monitor psychiatrist virtual therapy services for Postpartum Depression</p>
      </div>

      {/* Overview Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <p className="text-sm text-muted-foreground">Total Services</p>
            <p className="text-2xl font-bold mt-2 text-blue-500">{services.length}</p>
          </CardContent>
        </Card>
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <p className="text-sm text-muted-foreground">Active Services</p>
            <p className="text-2xl font-bold mt-2 text-green-500">
              {services.filter((s) => s.status?.toLowerCase() === 'active').length}
            </p>
          </CardContent>
        </Card>
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <p className="text-sm text-muted-foreground">Avg. Service Fee</p>
            <p className="text-2xl font-bold mt-2 text-purple-500">
              Rs {services.length > 0 ? Math.round(services.reduce((sum, s) => sum + s.fee, 0) / services.length) : 0}
            </p>
          </CardContent>
        </Card>
      </div>

      {/* Search Bar */}
      <Card className="bg-card border-border">
        <CardContent className="pt-6">
          <div className="relative">
            <Search className="absolute left-3 top-3 w-4 h-4 text-muted-foreground" />
            <Input
              placeholder="Search by doctor name, service type, or description..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="pl-10 bg-background border-border"
            />
          </div>
        </CardContent>
      </Card>

      {/* Services Table */}
      <Card className="bg-card border-border">
        <CardHeader>
          <CardTitle>Virtual Therapy Services - PPD</CardTitle>
          <CardDescription>All available virtual therapy services for postpartum depression treatment</CardDescription>
        </CardHeader>
        <CardContent>
          {loading ? (
            <div className="flex justify-center items-center py-8">
              <Loader2 className="w-8 h-8 animate-spin text-muted-foreground" />
            </div>
          ) : filteredServices.length === 0 ? (
            <div className="text-center py-8">
              <p className="text-muted-foreground">No services found</p>
            </div>
          ) : (
            <div className="overflow-x-auto">
              <Table>
                <TableHeader>
                  <TableRow className="border-border hover:bg-transparent">
                    <TableHead>Doctor Name</TableHead>
                    <TableHead>Service Type</TableHead>
                    <TableHead>Duration</TableHead>
                    <TableHead>Fee (Rs)</TableHead>
                    <TableHead>Status</TableHead>
                    <TableHead>Available Slots</TableHead>
                    <TableHead>Action</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {filteredServices.map((service) => {
                    const totalSlots = service.slots?.reduce((sum, slot) => sum + (slot.times?.length || 0), 0) || 0
                    return (
                      <TableRow key={service.id} className="border-border hover:bg-accent/50">
                        <TableCell className="font-medium text-foreground">{service.doctorName}</TableCell>
                        <TableCell className="text-foreground">{service.serviceType}</TableCell>
                        <TableCell className="text-foreground">{service.duration} min</TableCell>
                        <TableCell className="text-foreground font-semibold">Rs {service.fee}</TableCell>
                        <TableCell>
                          <Badge className={`gap-2 ${getStatusColor(service.status)}`}>
                            {getStatusIcon(service.status)}
                            {service.status || 'Unknown'}
                          </Badge>
                        </TableCell>
                        <TableCell className="text-foreground">{totalSlots} slots</TableCell>
                        <TableCell>
                          <Button
                            variant="ghost"
                            size="sm"
                            onClick={() => {
                              setSelectedService(service)
                              setViewDialogOpen(true)
                            }}
                            className="text-primary hover:text-primary hover:bg-primary/10"
                          >
                            <Eye className="w-4 h-4 mr-1" />
                            View
                          </Button>
                        </TableCell>
                      </TableRow>
                    )
                  })}
                </TableBody>
              </Table>
            </div>
          )}
        </CardContent>
      </Card>

      {/* View Dialog */}
      <Dialog open={viewDialogOpen} onOpenChange={setViewDialogOpen}>
        <DialogContent className="max-w-2xl bg-card border-border">
          <DialogHeader>
            <DialogTitle>Service Details - PPD Virtual Therapy</DialogTitle>
            <DialogDescription>Complete service information and availability</DialogDescription>
          </DialogHeader>
          {selectedService && (
            <div className="space-y-6">
              {/* Basic Info */}
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <p className="text-sm text-muted-foreground">Doctor Name</p>
                  <p className="text-lg font-semibold text-foreground">{selectedService.doctorName}</p>
                </div>
                <div>
                  <p className="text-sm text-muted-foreground">Therapy Type</p>
                  <p className="text-lg font-semibold text-foreground">Virtual (Video)</p>
                </div>
                <div>
                  <p className="text-sm text-muted-foreground">Condition</p>
                  <p className="text-lg font-semibold text-foreground">Postpartum Depression</p>
                </div>
                <div>
                  <p className="text-sm text-muted-foreground">Session Duration</p>
                  <p className="text-lg font-semibold text-foreground">{selectedService.duration} minutes</p>
                </div>
                <div>
                  <p className="text-sm text-muted-foreground">Fee per Session</p>
                  <p className="text-lg font-semibold text-foreground">Rs {selectedService.fee}</p>
                </div>
              </div>

              {/* Description */}
              <div>
                <p className="text-sm text-muted-foreground mb-2">Service Description</p>
                <p className="text-foreground">{selectedService.description}</p>
              </div>

              {/* Status */}
              <div>
                <p className="text-sm text-muted-foreground mb-2">Status</p>
                <Badge className={`gap-2 ${getStatusColor(selectedService.status)}`}>
                  {getStatusIcon(selectedService.status)}
                  {selectedService.status || 'Unknown'}
                </Badge>
              </div>

              {/* Available Slots */}
              <div>
                <p className="text-sm text-muted-foreground mb-3">Available Slots</p>
                {selectedService.slots && selectedService.slots.length > 0 ? (
                  <div className="space-y-3">
                    {selectedService.slots.map((slot, idx) => (
                      <div key={idx} className="bg-background/50 p-3 rounded-lg border border-border">
                        <p className="font-semibold text-foreground capitalize mb-2">{slot.day}</p>
                        <div className="flex flex-wrap gap-2">
                          {slot.times?.map((time, timeIdx) => (
                            <Badge key={timeIdx} variant="secondary" className="bg-primary/20 text-primary">
                              {time}
                            </Badge>
                          ))}
                        </div>
                      </div>
                    ))}
                  </div>
                ) : (
                  <p className="text-muted-foreground">No slots available</p>
                )}
              </div>
            </div>
          )}
        </DialogContent>
      </Dialog>
    </div>
  )
}
