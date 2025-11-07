"use client"

import { useState, useEffect } from 'react'
import { collection, query, orderBy, onSnapshot } from 'firebase/firestore'
import { db } from '@/lib/firebase'
import { Button } from './ui/button'
import { Input } from './ui/input'
import {
  Table,
  TableBody,
  TableCaption,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "./ui/table"
import { formatDate } from '@/lib/utils'
import { MoreVertical } from 'lucide-react'

interface Consultation {
  id: string
  patientName: string
  doctorName: string
  type: string
  date: Date
  status: 'completed' | 'scheduled' | 'cancelled'
  fee: number
}

export default function ConsultationsTable() {
  const [consultations, setConsultations] = useState<Consultation[]>([])
  const [loading, setLoading] = useState(true)
  const [searchTerm, setSearchTerm] = useState('')

  useEffect(() => {
    setLoading(true)
    const consultationsRef = collection(db, 'consultations')
    const consultationsQuery = query(consultationsRef, orderBy('date', 'desc'))

    // Set up real-time listener
    const unsubscribe = onSnapshot(
      consultationsQuery,
      (snapshot) => {
        const consultationsData = snapshot.docs.map(doc => {
          const data = doc.data()
          return {
            id: doc.id,
            patientName: data.patientName || 'Unknown',
            doctorName: data.doctorName || 'Unknown Doctor',
            type: data.type || 'Consultation',
            date: data.date?.toDate?.() || data.timestamp?.toDate?.() || data.createdAt?.toDate?.() || new Date(),
            status: data.status || 'scheduled',
            fee: data.fee || data.amount || 0
          } as Consultation
        })
        setConsultations(consultationsData)
        setLoading(false)
      },
      (error) => {
        console.error('Error fetching consultations:', error)
        setLoading(false)
      }
    )

    // Cleanup listener on unmount
    return () => unsubscribe()
  }, [])

  const filteredConsultations = consultations.filter(consultation => {
    const searchLower = searchTerm.toLowerCase()
    return (
      consultation.patientName?.toLowerCase().includes(searchLower) ||
      consultation.doctorName?.toLowerCase().includes(searchLower) ||
      consultation.type?.toLowerCase().includes(searchLower)
    )
  })

  if (loading) {
    return <div>Loading...</div>
  }

  return (
    <div className="space-y-4">
      <div className="flex justify-between items-center">
        <Input
          placeholder="Search consultations..."
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
          className="max-w-sm"
        />
        <Button>Schedule Consultation</Button>
      </div>

      <Table>
        <TableHeader>
          <TableRow>
            <TableHead>Patient</TableHead>
            <TableHead>Doctor</TableHead>
            <TableHead>Type</TableHead>
            <TableHead>Date</TableHead>
            <TableHead>Status</TableHead>
            <TableHead>Fee</TableHead>
            <TableHead className="text-right">Actions</TableHead>
          </TableRow>
        </TableHeader>
        <TableBody>
          {filteredConsultations.map((consultation) => (
            <TableRow key={consultation.id}>
              <TableCell>{consultation.patientName || 'Unknown'}</TableCell>
              <TableCell>{consultation.doctorName}</TableCell>
              <TableCell>{consultation.type}</TableCell>
              <TableCell>{formatDate(consultation.date)}</TableCell>
              <TableCell>
                <span className={`px-2 py-1 rounded-full text-xs ${
                  consultation.status === 'completed' ? 'bg-green-500/10 text-green-500' :
                  consultation.status === 'scheduled' ? 'bg-blue-500/10 text-blue-500' :
                  'bg-gray-500/10 text-gray-500'
                }`}>
                  {consultation.status}
                </span>
              </TableCell>
              <TableCell>{consultation.fee}</TableCell>
              <TableCell className="text-right">
                <Button variant="ghost" size="icon">
                  <MoreVertical className="h-4 w-4" />
                </Button>
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </div>
  )
}