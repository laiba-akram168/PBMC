import { useEffect, useState } from 'react';
import { collection, onSnapshot, doc, getDoc } from 'firebase/firestore';
import { db } from '@/lib/firebase';

export interface Appointment {
  id: string;
  patient: string;
  patientId: string;
  doctor: string;
  doctorId: string;
  type: string;
  date: string;
  status: 'Completed' | 'Pending' | 'In Progress';
  fee: string;
  createdAt?: any;
}

export interface Doctor {
  id: string;
  name: string;
  email: string;
  specialization: string;
  rating?: number;
  reviews?: number;
  consultationFee?: string;
  status: 'Active' | 'Inactive';
  monthlyClients?: number;
}

export interface Caretaker {
  id: string;
  name: string;
  specialization: string;
  rating: number;
  reviews: number;
  hourlyRate: string;
  status: 'Available' | 'Busy';
  activeBookings: number;
}

export function useAppointments() {
  const [appointments, setAppointments] = useState<Appointment[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onSnapshot(
      collection(db, 'therapy_requests'),
      async (snapshot) => {
        const appointmentsData: Appointment[] = [];

        for (const docSnap of snapshot.docs) {
          const data = docSnap.data();

          // Fetch mother name (patient)
          let patientName = data.motherName || 'Unknown';
          if (data.motherId && (!patientName || patientName === 'Unknown')) {
            try {
              // Try mother-profiles collection first
              const motherDoc = await getDoc(doc(db, 'mother-profiles', data.motherId));
              if (motherDoc.exists()) {
                const motherData = motherDoc.data();
                patientName = motherData.name || motherData.fullName || motherData.displayName || 'Unknown';
              } else {
                // Fallback to users collection
                const userDoc = await getDoc(doc(db, 'users', data.motherId));
                if (userDoc.exists()) {
                  const userData = userDoc.data();
                  patientName = userData.displayName || userData.name || 'Unknown';
                }
              }
            } catch (err) {
              console.error('Error fetching mother:', err);
            }
          }

          // Fetch doctor name
          let doctorName = 'Unknown';
          if (data.doctorId) {
            try {
              const doctorDoc = await getDoc(doc(db, 'Doctors', data.doctorId));
              if (doctorDoc.exists()) {
                const doctorData = doctorDoc.data();
                doctorName = doctorData.name || doctorData.displayName || 'Dr. Unknown';
              }
            } catch (err) {
              console.error('Error fetching doctor:', err);
            }
          }

          appointmentsData.push({
            id: docSnap.id,
            patient: patientName,
            patientId: data.motherId || '',
            doctor: doctorName,
            doctorId: data.doctorId || '',
            type: data.method === 'video' ? 'Virtual Therapy' : 'Consultation',
            date: data.slotLabel || 
                  (data.startAt?.toDate?.()?.toISOString().split('T')[0]) ||
                  new Date().toISOString().split('T')[0],
            status: data.status || 'Pending',
            fee: data.fee ? `Rs ${data.fee}` : 'TBD',
            createdAt: data.createdAt,
          });
        }

        setAppointments(appointmentsData);
        setLoading(false);
      },
      (err) => {
        console.error('Error fetching appointments:', err);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  return { appointments, loading };
}

export function useDoctors() {
  const [doctors, setDoctors] = useState<Doctor[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onSnapshot(
      collection(db, 'Doctors'),
      (snapshot) => {
        const doctorsData: Doctor[] = [];
        snapshot.forEach((doc) => {
          const data = doc.data();
          doctorsData.push({
            id: doc.id,
            name: data.name || data.displayName || 'Unknown',
            email: data.email || '',
            specialization: data.specialization || data.specialty || 'General',
            rating: data.rating || 4.5,
            reviews: data.reviews || 0,
            consultationFee: data.consultationFee || data.fee || '$60',
            status: data.status || 'Active',
            monthlyClients: data.monthlyClients || 0,
          });
        });
        setDoctors(doctorsData);
        setLoading(false);
      },
      (err) => {
        console.error('Error fetching doctors:', err);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  return { doctors, loading };
}

export function useNutritionists() {
  const [nutritionists, setNutritionists] = useState<Doctor[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onSnapshot(
      collection(db, 'psychiatrist'),
      (snapshot) => {
        const nutritionistsData: Doctor[] = [];
        snapshot.forEach((doc) => {
          const data = doc.data();
          nutritionistsData.push({
            id: doc.id,
            name: data.name || data.displayName || 'Unknown',
            email: data.email || '',
            specialization: data.specialization || data.specialty || 'Nutrition',
            rating: data.rating || 4.5,
            reviews: data.reviews || 0,
            consultationFee: data.consultationFee || data.fee || '$55',
            status: data.status || 'Active',
            monthlyClients: data.monthlyClients || 0,
          });
        });
        setNutritionists(nutritionistsData);
        setLoading(false);
      },
      (err) => {
        console.error('Error fetching nutritionists:', err);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  return { nutritionists, loading };
}

export function useCaretakers() {
  const [caretakers, setCaretakers] = useState<Caretaker[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Fetch users with role 'Caretaker'
    const unsubscribe = onSnapshot(
      collection(db, 'users'),
      (snapshot) => {
        const caretakersData: Caretaker[] = [];
        snapshot.forEach((doc) => {
          const data = doc.data();
          if (data.role === 'Caretaker') {
            caretakersData.push({
              id: doc.id,
              name: data.name || data.displayName || 'Unknown',
              specialization: data.specialization || 'Home Care',
              rating: data.rating || 4.5,
              reviews: data.reviews || 0,
              hourlyRate: data.hourlyRate || data.rate || '$25',
              status: data.availability || data.status || 'Available',
              activeBookings: data.activeBookings || 0,
            });
          }
        });
        setCaretakers(caretakersData);
        setLoading(false);
      },
      (err) => {
        console.error('Error fetching caretakers:', err);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  return { caretakers, loading };
}
