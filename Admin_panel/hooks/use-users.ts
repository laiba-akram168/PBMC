import { useEffect, useState } from 'react';
import { collection, onSnapshot, doc, updateDoc, deleteDoc, setDoc } from 'firebase/firestore';
import { db } from '@/lib/firebase';

export interface User {
  id: string;
  name: string;
  email: string;
  role: 'Mother' | 'Doctor' | 'Caretaker' | 'Nutritionist' | 'Vendor' | 'Admin';
  status: 'Active' | 'Inactive';
  joinDate: string;
  createdAt?: any;
}

export function useUsers() {
  const [users, setUsers] = useState<User[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const unsubscribe = onSnapshot(
      collection(db, 'users'),
      (snapshot) => {
        const usersData: User[] = [];
        snapshot.forEach((doc) => {
          const data = doc.data();
          usersData.push({
            id: doc.id,
            name: data.name || data.displayName || 'Unknown',
            email: data.email || '',
            role: data.role || 'Mother',
            status: data.status || 'Active',
            joinDate: data.createdAt?.toDate?.()?.toISOString().split('T')[0] || new Date().toISOString().split('T')[0],
            createdAt: data.createdAt,
          });
        });
        setUsers(usersData);
        setLoading(false);
      },
      (err) => {
        console.error('Error fetching users:', err);
        setError(err.message);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  const updateUser = async (userId: string, updates: Partial<User>) => {
    try {
      const userRef = doc(db, 'users', userId);
      await updateDoc(userRef, updates as any);
      return { success: true };
    } catch (err: any) {
      console.error('Error updating user:', err);
      return { success: false, error: err.message };
    }
  };

  const deleteUser = async (userId: string) => {
    try {
      await deleteDoc(doc(db, 'users', userId));
      return { success: true };
    } catch (err: any) {
      console.error('Error deleting user:', err);
      return { success: false, error: err.message };
    }
  };

  const createUser = async (user: Omit<User, 'id'>) => {
    try {
      const userRef = doc(collection(db, 'users'));
      await setDoc(userRef, {
        ...user,
        createdAt: new Date(),
      });
      return { success: true, id: userRef.id };
    } catch (err: any) {
      console.error('Error creating user:', err);
      return { success: false, error: err.message };
    }
  };

  return { users, loading, error, updateUser, deleteUser, createUser };
}
