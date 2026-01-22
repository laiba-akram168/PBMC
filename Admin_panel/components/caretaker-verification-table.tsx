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
  getDocs,
  writeBatch,
} from 'firebase/firestore'
import { db } from '@/lib/firebase'
import { initializeApp } from 'firebase/app'
import { getAuth, createUserWithEmailAndPassword } from 'firebase/auth'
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
  MapPin,
  Award,
  Calendar,
  AlertCircle,
  Trash2,
  Download,
  ImageIcon,
} from 'lucide-react'
import { toast } from '@/hooks/use-toast'

interface CaretakerVerification {
  id: string
  firstName: string
  lastName: string
  email: string
  phone?: string
  experience: number
  verificationDocUrl: string
  availability: {
    from: string
    to: string
  }
  initialAmount: string
  location: string
  userType: string
  isApproved: boolean
  approvalStatus: 'pending' | 'approved' | 'rejected'
  createdAt: Timestamp
  approvedAt?: Timestamp
  rejectionReason?: string
  rejectedAt?: Timestamp
  password: string
}

export default function CaretakerVerificationTable() {
  const [caretakers, setCaretakers] = useState<CaretakerVerification[]>([])
  const [loading, setLoading] = useState(true)
  const [selectedCaretaker, setSelectedCaretaker] =
    useState<CaretakerVerification | null>(null)
  const [viewDialogOpen, setViewDialogOpen] = useState(false)
  const [imageDialogOpen, setImageDialogOpen] = useState(false)
  const [approveDialogOpen, setApproveDialogOpen] = useState(false)
  const [rejectDialogOpen, setRejectDialogOpen] = useState(false)
  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false)
  const [rejectionReason, setRejectionReason] = useState('')
  const [processing, setProcessing] = useState(false)
  const [activeTab, setActiveTab] = useState('pending')

  useEffect(() => {
    let q

    if (activeTab === 'all') {
      q = query(
        collection(db, 'caretaker_registration'),
        orderBy('createdAt', 'desc')
      )
    } else if (activeTab === 'pending') {
      q = query(
        collection(db, 'caretaker_registration'),
        where('isApproved', '==', false),
        orderBy('createdAt', 'desc')
      )
    } else if (activeTab === 'approved') {
      q = query(
        collection(db, 'caretaker_registration'),
        where('isApproved', '==', true),
        orderBy('createdAt', 'desc')
      )
    } else {
      q = query(
        collection(db, 'caretaker_registration'),
        where('approvalStatus', '==', activeTab),
        orderBy('createdAt', 'desc')
      )
    }

    console.log(`📋 Fetching caretakers with status: ${activeTab}`)

    const unsubscribe = onSnapshot(
      q,
      (snapshot) => {
        console.log(`✅ Received ${snapshot.docs.length} caretaker records`)
        const caretakersData = snapshot.docs.map((doc) => ({
          ...doc.data(),
          id: doc.id,
        })) as CaretakerVerification[]
        
        caretakersData.forEach((c) => {
          console.log(`  - ${c.firstName} ${c.lastName} (${c.approvalStatus})`)
          if (c.verificationDocUrl) {
            console.log(`    📄 Document: ${c.verificationDocUrl.substring(0, 50)}...`)
          } else {
            console.warn(`    ⚠️ No verification document URL`)
          }
        })
        
        setCaretakers(caretakersData)
        setLoading(false)
      },
      (error) => {
        console.error('❌ Error fetching caretakers:', error)
        toast({
          title: 'Error',
          description: `Failed to fetch caretaker verifications: ${error.message}`,
          variant: 'destructive',
        })
        setLoading(false)
      }
    )

    return () => unsubscribe()
  }, [activeTab])

  const handleApprove = async () => {
    if (!selectedCaretaker) return

    setProcessing(true)
    try {
      // Update the caretaker_registration document to mark as approved
      const docRef = doc(db, 'caretaker_registration', selectedCaretaker.id)
      await updateDoc(docRef, {
        isApproved: true,
        approvalStatus: 'approved',
        approvedAt: Timestamp.now(),
      })

      // Send approval email
      try {
        await fetch('/api/send-email', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            email: selectedCaretaker.email,
            name: selectedCaretaker.firstName,
            type: 'caretaker_approval',
          }),
        })
      } catch (emailError) {
        console.error('Error sending email:', emailError)
      }

      toast({
        title: 'Caretaker Approved ✅',
        description: `${selectedCaretaker.firstName} ${selectedCaretaker.lastName} has been approved and can now login.`,
      })

      setApproveDialogOpen(false)
      setSelectedCaretaker(null)
    } catch (error: any) {
      console.error('Error approving caretaker:', error)
      toast({
        title: 'Error',
        description: error.message || 'Failed to approve caretaker',
        variant: 'destructive',
      })
    } finally {
      setProcessing(false)
    }
  }

  const handleReject = async () => {
    if (!selectedCaretaker || !rejectionReason.trim()) {
      toast({
        title: 'Error',
        description: 'Please provide a rejection reason',
        variant: 'destructive',
      })
      return
    }

    setProcessing(true)
    try {
      const docRef = doc(db, 'caretaker_registration', selectedCaretaker.id)
      await updateDoc(docRef, {
        approvalStatus: 'rejected',
        rejectionReason: rejectionReason.trim(),
        rejectedAt: Timestamp.now(),
      })

      // Send rejection email with reason
      try {
        await fetch('/api/send-email', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            email: selectedCaretaker.email,
            name: selectedCaretaker.firstName,
            type: 'caretaker_rejection',
            rejectionReason: rejectionReason.trim(),
          }),
        })
      } catch (emailError) {
        console.error('Error sending rejection email:', emailError)
      }

      toast({
        title: 'Caretaker Rejected',
        description: `${selectedCaretaker.firstName} ${selectedCaretaker.lastName} has been rejected and notification email sent.`,
      })

      setRejectDialogOpen(false)
      setRejectionReason('')
      setSelectedCaretaker(null)
    } catch (error) {
      console.error('Error rejecting caretaker:', error)
      toast({
        title: 'Error',
        description: 'Failed to reject caretaker',
        variant: 'destructive',
      })
    } finally {
      setProcessing(false)
    }
  }

  const handleDelete = async () => {
    if (!selectedCaretaker) return

    setProcessing(true)
    try {
      const response = await fetch('/api/delete-caretaker', {
        method: 'DELETE',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          caretakerId: selectedCaretaker.id,
        }),
      })

      const result = await response.json()

      if (!response.ok) {
        throw new Error(result.error || 'Failed to delete caretaker')
      }

      // Remove from local state
      setCaretakers(
        caretakers.filter((c) => c.id !== selectedCaretaker.id)
      )

      toast({
        title: 'Caretaker Deleted ✓',
        description: `${selectedCaretaker.firstName} ${selectedCaretaker.lastName} and ${result.deletedBookingsCount} associated bookings have been deleted.`,
      })

      setDeleteDialogOpen(false)
      setSelectedCaretaker(null)
    } catch (error) {
      console.error('Error deleting caretaker:', error)
      toast({
        title: 'Error',
        description: error instanceof Error ? error.message : 'Failed to delete caretaker',
        variant: 'destructive',
      })
    } finally {
      setProcessing(false)
    }
  }

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'pending':
        return 'bg-yellow-500/20 text-yellow-400'
      case 'approved':
        return 'bg-green-500/20 text-green-400'
      case 'rejected':
        return 'bg-red-500/20 text-red-400'
      default:
        return 'bg-gray-500/20 text-gray-400'
    }
  }

  const getStatusIcon = (status: string) => {
    switch (status) {
      case 'pending':
        return <Clock className="w-4 h-4" />
      case 'approved':
        return <CheckCircle className="w-4 h-4" />
      case 'rejected':
        return <XCircle className="w-4 h-4" />
      default:
        return null
    }
  }

  if (loading) {
    return (
      <div className="flex items-center justify-center p-8">
        <div className="text-center">
          <Clock className="w-8 h-8 animate-spin mx-auto mb-2" />
          <p>Loading caretaker verifications...</p>
        </div>
      </div>
    )
  }

  return (
    <div className="space-y-4">
      <Tabs value={activeTab} onValueChange={setActiveTab}>
        <TabsList>
          <TabsTrigger value="pending">
            Pending ({caretakers.filter(c => c.approvalStatus === 'pending').length})
          </TabsTrigger>
          <TabsTrigger value="approved">
            Approved ({caretakers.filter(c => c.approvalStatus === 'approved').length})
          </TabsTrigger>
          <TabsTrigger value="rejected">
            Rejected ({caretakers.filter(c => c.approvalStatus === 'rejected').length})
          </TabsTrigger>
          <TabsTrigger value="all">All</TabsTrigger>
        </TabsList>

        <TabsContent value={activeTab} className="space-y-4">
          {caretakers.length === 0 ? (
            <Card>
              <CardContent className="pt-6 text-center text-muted-foreground">
                No caretaker verifications found
              </CardContent>
            </Card>
          ) : (
            <div className="border rounded-lg overflow-hidden">
              <Table>
                <TableHeader>
                  <TableRow className="bg-muted">
                    <TableHead>Name</TableHead>
                    <TableHead>Email</TableHead>
                    <TableHead>Experience</TableHead>
                    <TableHead>Location</TableHead>
                    <TableHead>Status</TableHead>
                    <TableHead>Applied</TableHead>
                    <TableHead className="text-right">Actions</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {caretakers.map((caretaker) => (
                    <TableRow key={caretaker.id}>
                      <TableCell className="font-medium">
                        {caretaker.firstName} {caretaker.lastName}
                      </TableCell>
                      <TableCell>{caretaker.email}</TableCell>
                      <TableCell>{caretaker.experience} years</TableCell>
                      <TableCell>{caretaker.location}</TableCell>
                      <TableCell>
                        <div className="flex items-center gap-2">
                          {getStatusIcon(caretaker.approvalStatus)}
                          <Badge className={getStatusColor(caretaker.approvalStatus)}>
                            {caretaker.approvalStatus.charAt(0).toUpperCase() +
                              caretaker.approvalStatus.slice(1)}
                          </Badge>
                        </div>
                      </TableCell>
                      <TableCell className="text-sm text-muted-foreground">
                        {caretaker.createdAt?.toDate?.().toLocaleDateString?.() ||
                          'N/A'}
                      </TableCell>
                      <TableCell className="text-right space-x-2">
                        <Button
                          variant="ghost"
                          size="sm"
                          onClick={() => {
                            setSelectedCaretaker(caretaker)
                            setViewDialogOpen(true)
                          }}
                        >
                          <Eye className="w-4 h-4" />
                        </Button>
                        {caretaker.approvalStatus === 'pending' && (
                          <>
                            <Button
                              variant="ghost"
                              size="sm"
                              className="text-green-600 hover:text-green-700"
                              onClick={() => {
                                setSelectedCaretaker(caretaker)
                                setApproveDialogOpen(true)
                              }}
                            >
                              <CheckCircle className="w-4 h-4" />
                            </Button>
                            <Button
                              variant="ghost"
                              size="sm"
                              className="text-red-600 hover:text-red-700"
                              onClick={() => {
                                setSelectedCaretaker(caretaker)
                                setRejectDialogOpen(true)
                              }}
                            >
                              <XCircle className="w-4 h-4" />
                            </Button>
                          </>
                        )}
                        <Button
                          variant="ghost"
                          size="sm"
                          className="text-red-600 hover:text-red-700"
                          onClick={() => {
                            setSelectedCaretaker(caretaker)
                            setDeleteDialogOpen(true)
                          }}
                        >
                          <Trash2 className="w-4 h-4" />
                        </Button>
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </div>
          )}
        </TabsContent>
      </Tabs>

      {/* View Details Dialog */}
      <Dialog open={viewDialogOpen} onOpenChange={setViewDialogOpen}>
        <DialogContent className="max-w-2xl max-h-[90vh] overflow-y-auto">
          <DialogHeader>
            <DialogTitle>
              {selectedCaretaker?.firstName} {selectedCaretaker?.lastName}
            </DialogTitle>
            <DialogDescription>Verification Details</DialogDescription>
          </DialogHeader>

          {selectedCaretaker && (
            <div className="space-y-6">
              {/* Basic Info */}
              <Card>
                <CardHeader>
                  <CardTitle className="text-base">Basic Information</CardTitle>
                </CardHeader>
                <CardContent className="space-y-4">
                  <div className="grid grid-cols-2 gap-4">
                    <div>
                      <Label className="text-muted-foreground">First Name</Label>
                      <p className="font-medium">{selectedCaretaker.firstName}</p>
                    </div>
                    <div>
                      <Label className="text-muted-foreground">Last Name</Label>
                      <p className="font-medium">{selectedCaretaker.lastName}</p>
                    </div>
                    <div>
                      <Label className="text-muted-foreground">Email</Label>
                      <p className="font-medium">{selectedCaretaker.email}</p>
                    </div>
                    <div>
                      <Label className="text-muted-foreground">Experience</Label>
                      <p className="font-medium">
                        {selectedCaretaker.experience} years
                      </p>
                    </div>
                    <div>
                      <Label className="text-muted-foreground">Location</Label>
                      <p className="font-medium">{selectedCaretaker.location}</p>
                    </div>
                    <div>
                      <Label className="text-muted-foreground">Initial Amount</Label>
                      <p className="font-medium">
                        PKR {selectedCaretaker.initialAmount}
                      </p>
                    </div>
                  </div>
                </CardContent>
              </Card>

              {/* Availability */}
              <Card>
                <CardHeader>
                  <CardTitle className="text-base">Service Hours</CardTitle>
                </CardHeader>
                <CardContent>
                  <div className="flex items-center gap-4">
                    <div>
                      <Label className="text-muted-foreground">From</Label>
                      <p className="font-medium">
                        {selectedCaretaker.availability?.from}
                      </p>
                    </div>
                    <div>
                      <Label className="text-muted-foreground">To</Label>
                      <p className="font-medium">
                        {selectedCaretaker.availability?.to}
                      </p>
                    </div>
                  </div>
                </CardContent>
              </Card>

              {/* Verification Document */}
              <Card>
                <CardHeader>
                  <CardTitle className="text-base">Verification Document</CardTitle>
                </CardHeader>
                <CardContent>
                  {selectedCaretaker.verificationDocUrl ? (
                    <Button
                      variant="outline"
                      onClick={() => {
                        setImageDialogOpen(true)
                      }}
                      className="w-full"
                    >
                      <ImageIcon className="w-4 h-4 mr-2" />
                      View Document
                    </Button>
                  ) : (
                    <p className="text-muted-foreground">No document provided</p>
                  )}
                </CardContent>
              </Card>

              {/* Status */}
              <Card>
                <CardHeader>
                  <CardTitle className="text-base">Status</CardTitle>
                </CardHeader>
                <CardContent className="space-y-2">
                  <div>
                    <Label className="text-muted-foreground">Current Status</Label>
                    <div className="flex items-center gap-2 mt-1">
                      {getStatusIcon(selectedCaretaker.approvalStatus)}
                      <Badge className={getStatusColor(selectedCaretaker.approvalStatus)}>
                        {selectedCaretaker.approvalStatus.charAt(0).toUpperCase() +
                          selectedCaretaker.approvalStatus.slice(1)}
                      </Badge>
                    </div>
                  </div>

                  {selectedCaretaker.rejectionReason && (
                    <div>
                      <Label className="text-muted-foreground">Rejection Reason</Label>
                      <p className="font-medium text-red-400 mt-1">
                        {selectedCaretaker.rejectionReason}
                      </p>
                    </div>
                  )}
                </CardContent>
              </Card>
            </div>
          )}

          <DialogFooter>
            <Button variant="outline" onClick={() => setViewDialogOpen(false)}>
              Close
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Image Viewer Dialog */}
      <Dialog open={imageDialogOpen} onOpenChange={setImageDialogOpen}>
        <DialogContent className="max-w-4xl">
          <DialogHeader>
            <DialogTitle className="flex items-center justify-between">
              <span>ID Proof Verification</span>
              {selectedCaretaker?.verificationDocUrl && (
                <a
                  href={selectedCaretaker.verificationDocUrl}
                  download
                  className="ml-4 inline-flex items-center justify-center rounded-md text-sm font-medium ring-offset-background transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:pointer-events-none disabled:opacity-50 bg-blue-600 text-white hover:bg-blue-700 h-9 px-4 py-2"
                >
                  <svg
                    xmlns="http://www.w3.org/2000/svg"
                    width="16"
                    height="16"
                    viewBox="0 0 24 24"
                    fill="none"
                    stroke="currentColor"
                    strokeWidth="2"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                    className="mr-2"
                  >
                    <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
                    <polyline points="7 10 12 15 17 10" />
                    <line x1="12" y1="15" x2="12" y2="3" />
                  </svg>
                  Download
                </a>
              )}
            </DialogTitle>
          </DialogHeader>

          <div className="space-y-4">
            {/* Document Preview */}
            <div className="bg-muted/50 rounded-lg p-4 overflow-auto max-h-96">
              {selectedCaretaker?.verificationDocUrl && (
                <img
                  src={selectedCaretaker.verificationDocUrl}
                  alt="Verification Document"
                  className="w-full h-auto rounded-lg border border-border"
                />
              )}
            </div>

            {/* Document Information */}
            <div className="grid grid-cols-2 gap-4 pt-4 border-t border-border">
              <div>
                <p className="text-sm text-muted-foreground mb-1">Document Type</p>
                <p className="font-semibold text-white">ID Proof</p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground mb-1">Caretaker Name</p>
                <p className="font-semibold text-white">
                  {selectedCaretaker?.firstName} {selectedCaretaker?.lastName}
                </p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground mb-1">Email</p>
                <p className="font-semibold text-sm text-white">{selectedCaretaker?.email}</p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground mb-1">Phone</p>
                <p className="font-semibold text-sm text-white">{selectedCaretaker?.phoneNumber}</p>
              </div>
            </div>

            {/* Approval Actions */}
            <div className="flex gap-2 pt-4 border-t">
              <Button
                onClick={() => {
                  setImageDialogOpen(false);
                  setApproveDialogOpen(true);
                }}
                className="flex-1 bg-green-600 hover:bg-green-700"
              >
                ✓ Approve
              </Button>
              <Button
                onClick={() => {
                  setImageDialogOpen(false);
                  setRejectDialogOpen(true);
                }}
                variant="destructive"
                className="flex-1"
              >
                ✕ Reject
              </Button>
            </div>
          </div>
        </DialogContent>
      </Dialog>

      {/* Approve Dialog */}
      <Dialog open={approveDialogOpen} onOpenChange={setApproveDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Approve Caretaker?</DialogTitle>
            <DialogDescription>
              Are you sure you want to approve{' '}
              <strong>
                {selectedCaretaker?.firstName} {selectedCaretaker?.lastName}
              </strong>
              ? They will receive a confirmation email and be able to login.
            </DialogDescription>
          </DialogHeader>

          <DialogFooter>
            <Button
              variant="outline"
              onClick={() => setApproveDialogOpen(false)}
              disabled={processing}
            >
              Cancel
            </Button>
            <Button
              onClick={handleApprove}
              disabled={processing}
              className="bg-green-600 hover:bg-green-700"
            >
              {processing ? 'Processing...' : 'Approve'}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Reject Dialog */}
      <Dialog open={rejectDialogOpen} onOpenChange={setRejectDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Reject Caretaker</DialogTitle>
            <DialogDescription>
              Please provide a reason for rejection
            </DialogDescription>
          </DialogHeader>

          <div className="space-y-4">
            <div>
              <Label htmlFor="reason">Rejection Reason</Label>
              <Textarea
                id="reason"
                placeholder="Enter the reason for rejection..."
                value={rejectionReason}
                onChange={(e) => setRejectionReason(e.target.value)}
                className="mt-2"
              />
            </div>
          </div>

          <DialogFooter>
            <Button
              variant="outline"
              onClick={() => {
                setRejectDialogOpen(false)
                setRejectionReason('')
              }}
              disabled={processing}
            >
              Cancel
            </Button>
            <Button
              onClick={handleReject}
              disabled={processing}
              className="bg-red-600 hover:bg-red-700"
            >
              {processing ? 'Processing...' : 'Reject'}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Delete Dialog */}
      <Dialog open={deleteDialogOpen} onOpenChange={setDeleteDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Delete Caretaker?</DialogTitle>
            <DialogDescription className="space-y-2">
              <p>
                Are you sure you want to delete{' '}
                <strong>
                  {selectedCaretaker?.firstName} {selectedCaretaker?.lastName}
                </strong>
                ?
              </p>
              <p className="text-red-400 font-semibold">
                ⚠️ This will also delete all bookings associated with this caretaker. This action cannot be undone.
              </p>
            </DialogDescription>
          </DialogHeader>

          <DialogFooter>
            <Button
              variant="outline"
              onClick={() => setDeleteDialogOpen(false)}
              disabled={processing}
            >
              Cancel
            </Button>
            <Button
              onClick={handleDelete}
              disabled={processing}
              className="bg-red-600 hover:bg-red-700"
            >
              {processing ? 'Deleting...' : 'Delete'}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  )
}
