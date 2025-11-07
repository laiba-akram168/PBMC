import { useEffect, useState } from 'react';
import { collection, onSnapshot, query, orderBy, limit, getDocs, doc, getDoc } from 'firebase/firestore';
import { db } from '@/lib/firebase';

export interface Transaction {
  id: string;
  type: 'Payment' | 'Marketplace' | 'Refund' | 'Withdrawal' | 'Commission';
  description: string;
  amount: string;
  from: string;
  fromId?: string;
  to: string;
  toId?: string;
  date: string;
  status: 'Completed' | 'Pending' | 'Failed';
  method: string;
}

export interface DoctorEarning {
  id: string;
  doctorId: string;
  doctorName: string;
  totalEarnings: number;
  pendingAmount: number;
  paidAmount: number;
  transactionCount: number;
  lastPaymentDate?: string;
}

export interface PurchasedPlan {
  id: string;
  userId: string;
  userName: string;
  planName: string;
  amount: number;
  doctorId?: string;
  doctorName?: string;
  purchaseDate: string;
  status: string;
}

export function useTransactions() {
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribers: (() => void)[] = [];
    let plansData: Transaction[] = [];
    let paymentsData: Transaction[] = [];

    const updateTransactions = () => {
      const allTransactions = [...plansData, ...paymentsData];
      allTransactions.sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime());
      setTransactions(allTransactions);
      setLoading(false);
    };

    // Real-time listener for purchased plans
    const plansRef = collection(db, 'purchased_plans');
    unsubscribers.push(
      onSnapshot(
        plansRef,
        async (snapshot) => {
          const planTransactions: Transaction[] = [];

          for (const planDoc of snapshot.docs) {
            const data = planDoc.data();

            let userName = 'Unknown';
            let doctorName = 'Unknown';

            // Fetch user name
            if (data.userId) {
              try {
                const userDoc = await getDoc(doc(db, 'users', data.userId));
                if (userDoc.exists()) {
                  const userData = userDoc.data();
                  userName = userData.name || userData.displayName || 'Unknown';
                }
              } catch (err) {
                console.error('Error fetching user:', err);
              }
            }

            // Fetch doctor name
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

            planTransactions.push({
              id: planDoc.id,
              type: 'Payment',
              description: `Plan Purchase - ${data.planName || 'Recovery Plan'}`,
              amount: `$${data.amount || 0}`,
              from: userName,
              fromId: data.userId,
              to: doctorName,
              toId: data.doctorId,
              date: data.purchaseDate?.toDate?.()?.toISOString().split('T')[0] ||
                    data.createdAt?.toDate?.()?.toISOString().split('T')[0] ||
                    new Date().toISOString().split('T')[0],
              status: data.paymentStatus || 'Completed',
              method: data.paymentMethod || 'Stripe',
            });
          }

          plansData = planTransactions;
          updateTransactions();
        },
        (error) => {
          console.error('Error fetching purchased plans:', error);
          setLoading(false);
        }
      )
    );

    // Real-time listener for payments
    const paymentsRef = collection(db, 'payments');
    unsubscribers.push(
      onSnapshot(
        paymentsRef,
        (snapshot) => {
          const paymentTransactions: Transaction[] = snapshot.docs.map(paymentDoc => {
            const data = paymentDoc.data();
            return {
              id: paymentDoc.id,
              type: data.type || 'Payment',
              description: data.description || 'Payment Transaction',
              amount: `$${data.amount || 0}`,
              from: data.fromName || data.userName || 'Customer',
              fromId: data.fromId || data.userId,
              to: data.toName || data.doctorName || 'Service Provider',
              toId: data.toId || data.doctorId,
              date: data.timestamp?.toDate?.()?.toISOString().split('T')[0] ||
                    data.createdAt?.toDate?.()?.toISOString().split('T')[0] ||
                    new Date().toISOString().split('T')[0],
              status: data.status || 'Completed',
              method: data.paymentMethod || 'Online',
            };
          });

          paymentsData = paymentTransactions;
          updateTransactions();
        },
        (error) => {
          console.error('Error fetching payments:', error);
          setLoading(false);
        }
      )
    );

    return () => {
      unsubscribers.forEach(unsub => unsub());
    };
  }, []);

  return { transactions, loading };
}

export function useDoctorEarnings() {
  const [earnings, setEarnings] = useState<DoctorEarning[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onSnapshot(
      collection(db, 'doctor_earnings'),
      async (snapshot) => {
        const earningsData: DoctorEarning[] = [];

        for (const docSnap of snapshot.docs) {
          const data = docSnap.data();

          // Fetch doctor name
          let doctorName = 'Unknown';
          try {
            const doctorDoc = await getDoc(doc(db, 'Doctors', docSnap.id));
            if (doctorDoc.exists()) {
              const doctorData = doctorDoc.data();
              doctorName = doctorData.name || doctorData.displayName || 'Dr. Unknown';
            }
          } catch (err) {
            console.error('Error fetching doctor:', err);
          }

          earningsData.push({
            id: docSnap.id,
            doctorId: docSnap.id,
            doctorName,
            totalEarnings: data.totalEarnings || 0,
            pendingAmount: data.pendingAmount || 0,
            paidAmount: data.paidAmount || 0,
            transactionCount: data.transactionCount || 0,
            lastPaymentDate: data.lastPaymentDate?.toDate?.()?.toISOString().split('T')[0],
          });
        }

        setEarnings(earningsData);
        setLoading(false);
      },
      (err) => {
        console.error('Error fetching doctor earnings:', err);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  return { earnings, loading };
}

export function usePurchasedPlans() {
  const [plans, setPlans] = useState<PurchasedPlan[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onSnapshot(
      collection(db, 'purchased_plans'),
      async (snapshot) => {
        const plansData: PurchasedPlan[] = [];

        for (const docSnap of snapshot.docs) {
          const data = docSnap.data();

          let userName = 'Unknown';
          let doctorName = 'Unknown';

          // Fetch user name
          if (data.userId) {
            try {
              const userDoc = await getDoc(doc(db, 'users', data.userId));
              if (userDoc.exists()) {
                const userData = userDoc.data();
                userName = userData.name || userData.displayName || 'Unknown';
              }
            } catch (err) {
              console.error('Error fetching user:', err);
            }
          }

          // Fetch doctor name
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

          plansData.push({
            id: docSnap.id,
            userId: data.userId || '',
            userName,
            planName: data.planName || 'Recovery Plan',
            amount: data.amount || 0,
            doctorId: data.doctorId,
            doctorName,
            purchaseDate: data.purchaseDate?.toDate?.()?.toISOString().split('T')[0] ||
                         data.createdAt?.toDate?.()?.toISOString().split('T')[0] ||
                         new Date().toISOString().split('T')[0],
            status: data.paymentStatus || 'Completed',
          });
        }

        setPlans(plansData);
        setLoading(false);
      },
      (err) => {
        console.error('Error fetching purchased plans:', err);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  return { plans, loading };
}

// Hook to get financial statistics
export function useFinancialStats() {
  const { transactions } = useTransactions();
  const { plans } = usePurchasedPlans();

  const totalRevenue = transactions
    .filter(t => t.status === 'Completed' && !t.amount.startsWith('-'))
    .reduce((sum, t) => sum + parseFloat(t.amount.replace('$', '')), 0);

  const totalRefunds = transactions
    .filter(t => t.type === 'Refund')
    .reduce((sum, t) => sum + Math.abs(parseFloat(t.amount.replace('$', ''))), 0);

  const totalPlanSales = plans.reduce((sum, p) => sum + p.amount, 0);

  return {
    totalRevenue,
    totalRefunds,
    totalPlanSales,
    transactionCount: transactions.length,
    planCount: plans.length,
  };
}
