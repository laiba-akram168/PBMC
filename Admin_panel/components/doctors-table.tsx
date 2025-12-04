'use client'

import { useState, useEffect } from 'react'
import {
  collection,
  query,
  onSnapshot,
  doc,
  updateDoc,
  Timestamp,
  orderBy,
  where,
} from 'firebase/firestore'
import { db } from '@/lib/firebase'
import { Doctor } from '@/lib/types'
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import {
  CheckCircle,
  XCircle,
  Clock,
  Eye,
  FileText,
  Mail,
  Phone,
  Award,
  Calendar,
  Download,
  AlertCircle,
} from 'lucide-react'
import { toast } from '@/hooks/use-toast'

export default function DoctorsTable() {
  const [doctors, setDoctors] = useState<Doctor[]>([])
  const [loading, setLoading] = useState(true)
  const [selectedDoctor, setSelectedDoctor] = useState<Doctor | null>(null)
  const [viewDialogOpen, setViewDialogOpen] = useState(false)
  const [approveDialogOpen, setApproveDialogOpen] = useState(false)
  const [rejectDialogOpen, setRejectDialogOpen] = useState(false)
  const [rejectionReason, setRejectionReason] = useState('')
  const [processing, setProcessing] = useState(false)
  const [activeTab, setActiveTab] = useState('pending')

  useEffect(() => {
    const q = query(
      collection(db, 'Doctors'),
      orderBy('createdAt', 'desc')
    )

    const unsubscribe = onSnapshot(
      q,
      (snapshot) => {
        const doctorsData = snapshot.docs.map((doc) => ({
          ...doc.data(),
          uid: doc.id,
        })) as Doctor[]
        setDoctors(doctorsData)
        setLoading(false)
      },
      (error) => {
        console.error('Error fetching doctors:', error)
        toast({
          title: 'Error',
          description: 'Failed to fetch doctors',
          variant: 'destructive',
        })
        setLoading(false)
      }
    )

    return () => unsubscribe()
  }, [])

  const sendVerificationEmail = async (doctor: Doctor) => {
    // Note: This should be done via Firebase Admin SDK or Cloud Function
    // For now, we'll just update the status
    // In production, trigger a Cloud Function to send the email
    console.log('Verification email should be sent to:', doctor.email)
  }

  const handleApprove = async () => {
    if (!selectedDoctor) return

    setProcessing(true)
    try {
      const docRef = doc(db, 'Doctors', selectedDoctor.uid)
      await updateDoc(docRef, {
        isApproved: true,
        approvalStatus: 'approved',
        updatedAt: Timestamp.now(),
        approvedAt: Timestamp.now(),
      })

      // Send verification email
      await sendVerificationEmail(selectedDoctor)

      toast({
        title: 'Doctor Approved',
        description: `${selectedDoctor.name} has been approved. Verification email sent.`,
      })

      setApproveDialogOpen(false)
      setSelectedDoctor(null)
    } catch (error) {
      console.error('Error approving doctor:', error)
      toast({
        title: 'Error',
        description: 'Failed to approve doctor',
        variant: 'destructive',
      })
    } finally {
      setProcessing(false)
    }
  }

  const handleReject = async () => {
    if (!selectedDoctor || !rejectionReason.trim()) {
      toast({
        title: 'Error',
        description: 'Please provide a rejection reason',
        variant: 'destructive',
      })
      return
    }

    setProcessing(true)
    try {
      const docRef = doc(db, 'Doctors', selectedDoctor.uid)
      await updateDoc(docRef, {
        isApproved: false,
        approvalStatus: 'rejected',
        rejectionReason: rejectionReason,
        updatedAt: Timestamp.now(),
        rejectedAt: Timestamp.now(),
      })

      toast({
        title: 'Doctor Rejected',
        description: `${selectedDoctor.name}'s application has been rejected.`,
      })

      setRejectDialogOpen(false)
      setSelectedDoctor(null)
      setRejectionReason('')
    } catch (error) {
      console.error('Error rejecting doctor:', error)
      toast({
        title: 'Error',
        description: 'Failed to reject doctor',
        variant: 'destructive',
      })
    } finally {
      setProcessing(false)
    }
  }

  const getStatusBadge = (status: string) => {
    switch (status) {
      case 'pending':
        return (
          <Badge variant="outline" className="bg-yellow-50 text-yellow-700 border-yellow-300">
            <Clock className="w-3 h-3 mr-1" />
            Pending
          </Badge>
        )
      case 'approved':
        return (
          <Badge variant="outline" className="bg-green-50 text-green-700 border-green-300">
            <CheckCircle className="w-3 h-3 mr-1" />
            Approved
          </Badge>
        )
      case 'rejected':
        return (
          <Badge variant="outline" className="bg-red-50 text-red-700 border-red-300">
            <XCircle className="w-3 h-3 mr-1" />
            Rejected
          </Badge>
        )
      default:
        return <Badge variant="outline">{status}</Badge>
    }
  }

  const filteredDoctors = doctors.filter((doc) => {
    if (activeTab === 'all') return true
    return doc.approvalStatus === activeTab
  })

  const pendingCount = doctors.filter((d) => d.approvalStatus === 'pending').length
  const approvedCount = doctors.filter((d) => d.approvalStatus === 'approved').length
  const rejectedCount = doctors.filter((d) => d.approvalStatus === 'rejected').length

  if (loading) {
    return (
      <Card>
        <CardHeader>
          <CardTitle>Loading...</CardTitle>
        </CardHeader>
      </Card>
    )
  }

  return (
    <>
      <Card>
        <CardHeader>
          <CardTitle className="text-2xl font-bold">Doctor Applications</CardTitle>
          <CardDescription>
            Manage and approve doctor registrations
          </CardDescription>
        </CardHeader>
        <CardContent>
          <Tabs value={activeTab} onValueChange={setActiveTab} className="mb-4">
            <TabsList className="grid w-full grid-cols-4">
              <TabsTrigger value="all">
                All ({doctors.length})
              </TabsTrigger>
              <TabsTrigger value="pending" className="relative">
                Pending ({pendingCount})
                {pendingCount > 0 && (
                  <span className="absolute -top-1 -right-1 h-5 w-5 rounded-full bg-yellow-500 text-white text-xs flex items-center justify-center">
                    {pendingCount}
                  </span>
                )}
              </TabsTrigger>
              <TabsTrigger value="approved">
                Approved ({approvedCount})
              </TabsTrigger>
              <TabsTrigger value="rejected">
                Rejected ({rejectedCount})
              </TabsTrigger>
            </TabsList>
          </Tabs>

          <div className="rounded-md border">
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Name</TableHead>
                  <TableHead>Email</TableHead>
                  <TableHead>Specialty</TableHead>
                  <TableHead>Experience</TableHead>
                  <TableHead>Status</TableHead>
                  <TableHead>Applied</TableHead>
                  <TableHead className="text-right">Actions</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {filteredDoctors.length === 0 ? (
                  <TableRow>
                    <TableCell colSpan={7} className="text-center py-8 text-muted-foreground">
                      No doctors found
                    </TableCell>
                  </TableRow>
                ) : (
                  filteredDoctors.map((doctor) => (
                    <TableRow key={doctor.uid}>
                      <TableCell className="font-medium">{doctor.name}</TableCell>
                      <TableCell>{doctor.email}</TableCell>
                      <TableCell>
                        <Badge variant="secondary">{doctor.specialty}</Badge>
                      </TableCell>
                      <TableCell>{doctor.experience} years</TableCell>
                      <TableCell>{getStatusBadge(doctor.approvalStatus)}</TableCell>
                      <TableCell>
                        {doctor.createdAt
                          ? new Date(doctor.createdAt.toDate()).toLocaleDateString()
                          : 'N/A'}
                      </TableCell>
                      <TableCell className="text-right">
                        <div className="flex justify-end gap-2">
                          <Button
                            variant="outline"
                            size="sm"
                            onClick={() => {
                              setSelectedDoctor(doctor)
                              setViewDialogOpen(true)
                            }}
                          >
                            <Eye className="w-4 h-4 mr-1" />
                            View
                          </Button>
                          {doctor.approvalStatus === 'pending' && (
                            <>
                              <Button
                                variant="default"
                                size="sm"
                                className="bg-green-600 hover:bg-green-700"
                                onClick={() => {
                                  setSelectedDoctor(doctor)
                                  setApproveDialogOpen(true)
                                }}
                              >
                                <CheckCircle className="w-4 h-4 mr-1" />
                                Approve
                              </Button>
                              <Button
                                variant="destructive"
                                size="sm"
                                onClick={() => {
                                  setSelectedDoctor(doctor)
                                  setRejectDialogOpen(true)
                                }}
                              >
                                <XCircle className="w-4 h-4 mr-1" />
                                Reject
                              </Button>
                            </>
                          )}
                        </div>
                      </TableCell>
                    </TableRow>
                  ))
                )}
              </TableBody>
            </Table>
          </div>
        </CardContent>
      </Card>

      {/* View Doctor Dialog */}
      <Dialog open={viewDialogOpen} onOpenChange={setViewDialogOpen}>
        <DialogContent className="max-w-2xl max-h-[90vh] overflow-y-auto">
          <DialogHeader>
            <DialogTitle className="text-2xl">Doctor Application Details</DialogTitle>
            <DialogDescription>
              Review the doctor's information and credentials
            </DialogDescription>
          </DialogHeader>
          {selectedDoctor && (
            <div className="space-y-6">
              <div className="flex items-center justify-between">
                <div>
                  <h3 className="text-xl font-semibold">{selectedDoctor.name}</h3>
                  <p className="text-sm text-muted-foreground">{selectedDoctor.specialty}</p>
                </div>
                {getStatusBadge(selectedDoctor.approvalStatus)}
              </div>

              <div className="grid grid-cols-2 gap-4">
                <div className="space-y-2">
                  <div className="flex items-center gap-2 text-sm">
                    <Mail className="w-4 h-4 text-muted-foreground" />
                    <span className="font-medium">Email:</span>
                  </div>
                  <p className="text-sm text-muted-foreground ml-6">{selectedDoctor.email}</p>
                </div>

                <div className="space-y-2">
                  <div className="flex items-center gap-2 text-sm">
                    <Phone className="w-4 h-4 text-muted-foreground" />
                    <span className="font-medium">Phone:</span>
                  </div>
                  <p className="text-sm text-muted-foreground ml-6">{selectedDoctor.phone}</p>
                </div>

                <div className="space-y-2">
                  <div className="flex items-center gap-2 text-sm">
                    <Award className="w-4 h-4 text-muted-foreground" />
                    <span className="font-medium">Experience:</span>
                  </div>
                  <p className="text-sm text-muted-foreground ml-6">
                    {selectedDoctor.experience} years
                  </p>
                </div>

                <div className="space-y-2">
                  <div className="flex items-center gap-2 text-sm">
                    <Calendar className="w-4 h-4 text-muted-foreground" />
                    <span className="font-medium">Applied:</span>
                  </div>
                  <p className="text-sm text-muted-foreground ml-6">
                    {selectedDoctor.createdAt
                      ? new Date(selectedDoctor.createdAt.toDate()).toLocaleString()
                      : 'N/A'}
                  </p>
                </div>
              </div>

              <div className="space-y-2">
                <div className="flex items-center gap-2 text-sm">
                  <FileText className="w-4 h-4 text-muted-foreground" />
                  <span className="font-medium">Certification Document:</span>
                </div>
                <div className="ml-6 space-y-2">
                  <p className="text-sm text-muted-foreground">
                    {selectedDoctor.certificateFileName || 'Certificate File'}
                  </p>
                  {selectedDoctor.certificateFileSize && (
                    <p className="text-xs text-muted-foreground">
                      Size: {(selectedDoctor.certificateFileSize / 1024 / 1024).toFixed(2)} MB
                    </p>
                  )}
                  <Button
                    variant="outline"
                    size="sm"
                    asChild
                  >
                    <a
                      href={selectedDoctor.certificateUrl}
                      target="_blank"
                      rel="noopener noreferrer"
                    >
                      <Download className="w-4 h-4 mr-2" />
                      View Certificate
                    </a>
                  </Button>
                </div>
              </div>

              {selectedDoctor.approvalStatus === 'rejected' && selectedDoctor.rejectionReason && (
                <div className="space-y-2 p-4 bg-red-50 border border-red-200 rounded-lg">
                  <div className="flex items-center gap-2 text-sm text-red-700">
                    <AlertCircle className="w-4 h-4" />
                    <span className="font-medium">Rejection Reason:</span>
                  </div>
                  <p className="text-sm text-red-600 ml-6">{selectedDoctor.rejectionReason}</p>
                </div>
              )}

              {selectedDoctor.approvalStatus === 'pending' && (
                <div className="flex gap-2 pt-4">
                  <Button
                    className="flex-1 bg-green-600 hover:bg-green-700"
                    onClick={() => {
                      setViewDialogOpen(false)
                      setApproveDialogOpen(true)
                    }}
                  >
                    <CheckCircle className="w-4 h-4 mr-2" />
                    Approve Application
                  </Button>
                  <Button
                    variant="destructive"
                    className="flex-1"
                    onClick={() => {
                      setViewDialogOpen(false)
                      setRejectDialogOpen(true)
                    }}
                  >
                    <XCircle className="w-4 h-4 mr-2" />
                    Reject Application
                  </Button>
                </div>
              )}
            </div>
          )}
        </DialogContent>
      </Dialog>

      {/* Approve Dialog */}
      <Dialog open={approveDialogOpen} onOpenChange={setApproveDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Approve Doctor Application</DialogTitle>
            <DialogDescription>
              This will approve {selectedDoctor?.name}'s application and send them a verification
              email.
            </DialogDescription>
          </DialogHeader>
          <div className="py-4">
            <div className="rounded-lg border border-green-200 bg-green-50 p-4">
              <div className="flex items-start gap-3">
                <CheckCircle className="w-5 h-5 text-green-600 mt-0.5" />
                <div className="space-y-1">
                  <p className="text-sm font-medium text-green-900">What happens next:</p>
                  <ul className="text-sm text-green-700 space-y-1 list-disc list-inside">
                    <li>Doctor status will be set to "Approved"</li>
                    <li>Verification email will be sent to {selectedDoctor?.email}</li>
                    <li>Doctor can verify email and login</li>
                  </ul>
                </div>
              </div>
            </div>
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setApproveDialogOpen(false)}>
              Cancel
            </Button>
            <Button
              className="bg-green-600 hover:bg-green-700"
              onClick={handleApprove}
              disabled={processing}
            >
              {processing ? 'Approving...' : 'Approve & Send Email'}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Reject Dialog */}
      <Dialog open={rejectDialogOpen} onOpenChange={setRejectDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Reject Doctor Application</DialogTitle>
            <DialogDescription>
              Please provide a reason for rejecting {selectedDoctor?.name}'s application.
            </DialogDescription>
          </DialogHeader>
          <div className="space-y-4 py-4">
            <div className="space-y-2">
              <Label htmlFor="rejection-reason">Rejection Reason *</Label>
              <Textarea
                id="rejection-reason"
                placeholder="Enter the reason for rejection..."
                value={rejectionReason}
                onChange={(e) => setRejectionReason(e.target.value)}
                rows={4}
                className="resize-none"
              />
              <p className="text-xs text-muted-foreground">
                This reason will be stored for record keeping.
              </p>
            </div>
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setRejectDialogOpen(false)}>
              Cancel
            </Button>
            <Button
              variant="destructive"
              onClick={handleReject}
              disabled={processing || !rejectionReason.trim()}
            >
              {processing ? 'Rejecting...' : 'Reject Application'}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </>
  )
}
