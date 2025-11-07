export interface Consultation {
  id: string
  patientName: string
  doctorName: string
  type: string
  date: Date
  status: 'completed' | 'scheduled' | 'cancelled'
  fee: number
}

export interface Caretaker {
  id: string
  name: string
  email: string
  role: 'caretaker'
  status: 'active' | 'inactive'
}

export interface Nutritionist {
  id: string
  name: string
  email: string
  role: 'nutritionist'
  status: 'active' | 'inactive'
}

export interface Booking {
  id: string
  patientId: string
  caretakerId: string
  startDate: Date
  endDate: Date
  status: 'active' | 'completed' | 'cancelled'
}

export const formatDate = (date: Date | null): string => {
  if (!date) return 'N/A'
  return new Intl.DateTimeFormat('en-US', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  }).format(date)
}