import { useEffect, useState, useMemo } from 'react';
import { collection, onSnapshot, query, where, orderBy, Timestamp, getDocs } from 'firebase/firestore';
import { db } from '@/lib/firebase';

export interface UserStats {
  totalUsers: number;
  mothers: number;
  doctors: number;
  caretakers: number;
  nutritionists: number;
  vendors: number;
  newUsersThisMonth: number;
  activeUsersThisWeek: number;
}

export interface ServiceStats {
  consultations: number;
  marketplace: number;
  caretakerServices: number;
  nutritionServices: number;
}

export interface RevenueData {
  month: string;
  consultations: number;
  marketplace: number;
  caretakers: number;
  nutrition: number;
  total: number;
}

export interface PerformanceData {
  week: string;
  users: number;
  consultations: number;
  orders: number;
  revenue: number;
}

export interface TopService {
  name: string;
  bookings: number;
  rating: number;
  revenue: string;
}

export interface TopProduct {
  name: string;
  sales: number;
  revenue: string;
}

// Real-time user statistics
export function useUserStats() {
  const [stats, setStats] = useState<UserStats>({
    totalUsers: 0,
    mothers: 0,
    doctors: 0,
    caretakers: 0,
    nutritionists: 0,
    vendors: 0,
    newUsersThisMonth: 0,
    activeUsersThisWeek: 0,
  });
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribers: (() => void)[] = [];
    let usersData = { mothers: 0, total: 0, newThisMonth: 0, activeThisWeek: 0 };
    let doctorsData = { count: 0, nutritionists: 0 };
    let caretakersData = 0;
    let vendorsData = 0;

    const updateStats = () => {
      setStats({
        totalUsers: usersData.total + doctorsData.count + caretakersData + vendorsData,
        mothers: usersData.mothers,
        doctors: doctorsData.count - doctorsData.nutritionists,
        caretakers: caretakersData,
        nutritionists: doctorsData.nutritionists,
        vendors: vendorsData,
        newUsersThisMonth: usersData.newThisMonth,
        activeUsersThisWeek: usersData.activeThisWeek,
      });
      setLoading(false);
    };

    const now = new Date();
    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);
    const startOfWeek = new Date(now);
    startOfWeek.setDate(now.getDate() - 7);

    // Users (mothers/patients)
    unsubscribers.push(
      onSnapshot(collection(db, 'users'), (snapshot) => {
        let newThisMonth = 0;
        let activeThisWeek = 0;

        snapshot.docs.forEach(doc => {
          const data = doc.data();
          const createdAt = data.createdAt?.toDate?.();
          const lastActive = data.lastActive?.toDate?.() || data.lastLogin?.toDate?.();

          if (createdAt && createdAt >= startOfMonth) newThisMonth++;
          if (lastActive && lastActive >= startOfWeek) activeThisWeek++;
        });

        usersData = {
          mothers: snapshot.size,
          total: snapshot.size,
          newThisMonth,
          activeThisWeek,
        };
        updateStats();
      })
    );

    // Doctors (includes nutritionists)
    unsubscribers.push(
      onSnapshot(collection(db, 'Doctors'), (snapshot) => {
        let nutritionists = 0;
        snapshot.docs.forEach(doc => {
          const data = doc.data();
          if (data.specialty?.toLowerCase().includes('nutrition') ||
              data.role?.toLowerCase().includes('nutrition')) {
            nutritionists++;
          }
        });
        doctorsData = { count: snapshot.size, nutritionists };
        updateStats();
      })
    );

    // Caretakers
    unsubscribers.push(
      onSnapshot(collection(db, 'caretakers'), (snapshot) => {
        caretakersData = snapshot.size;
        updateStats();
      })
    );

    // Vendors
    unsubscribers.push(
      onSnapshot(collection(db, 'vendors'), (snapshot) => {
        vendorsData = snapshot.size;
        updateStats();
      })
    );

    return () => unsubscribers.forEach(unsub => unsub());
  }, []);

  return { stats, loading };
}

// Real-time service statistics
export function useServiceStats() {
  const [stats, setStats] = useState<ServiceStats>({
    consultations: 0,
    marketplace: 0,
    caretakerServices: 0,
    nutritionServices: 0,
  });
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribers: (() => void)[] = [];
    let consultations = 0;
    let orders = 0;
    let caretakerBookings = 0;
    let nutritionBookings = 0;

    const updateStats = () => {
      setStats({
        consultations,
        marketplace: orders,
        caretakerServices: caretakerBookings,
        nutritionServices: nutritionBookings,
      });
      setLoading(false);
    };

    // Consultations/Bookings
    unsubscribers.push(
      onSnapshot(collection(db, 'bookings'), (snapshot) => {
        consultations = snapshot.size;
        updateStats();
      })
    );

    // Marketplace orders
    unsubscribers.push(
      onSnapshot(collection(db, 'orders'), (snapshot) => {
        orders = snapshot.size;
        updateStats();
      })
    );

    // Caretaker bookings
    unsubscribers.push(
      onSnapshot(collection(db, 'caretaker_bookings'), (snapshot) => {
        caretakerBookings = snapshot.size;
        updateStats();
      })
    );

    // Nutrition consultations
    unsubscribers.push(
      onSnapshot(collection(db, 'nutrition_bookings'), (snapshot) => {
        nutritionBookings = snapshot.size;
        updateStats();
      })
    );

    return () => unsubscribers.forEach(unsub => unsub());
  }, []);

  return { stats, loading };
}

// Real-time revenue data for charts
export function useRevenueData() {
  const [revenueData, setRevenueData] = useState<RevenueData[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribers: (() => void)[] = [];
    const monthlyData: Record<string, RevenueData> = {};

    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const currentYear = new Date().getFullYear();

    // Initialize all months
    months.forEach(month => {
      monthlyData[month] = {
        month,
        consultations: 0,
        marketplace: 0,
        caretakers: 0,
        nutrition: 0,
        total: 0,
      };
    });

    const updateRevenueData = () => {
      const data = months.map(month => ({
        ...monthlyData[month],
        total: monthlyData[month].consultations + monthlyData[month].marketplace +
               monthlyData[month].caretakers + monthlyData[month].nutrition,
      }));
      setRevenueData(data);
      setLoading(false);
    };

    // Listen to purchased plans for consultation revenue
    unsubscribers.push(
      onSnapshot(collection(db, 'purchased_plans'), (snapshot) => {
        // Reset consultations
        months.forEach(m => monthlyData[m].consultations = 0);

        snapshot.docs.forEach(doc => {
          const data = doc.data();
          const date = data.purchaseDate?.toDate?.() || data.createdAt?.toDate?.();
          if (date && date.getFullYear() === currentYear) {
            const month = months[date.getMonth()];
            monthlyData[month].consultations += data.amount || 0;
          }
        });
        updateRevenueData();
      })
    );

    // Listen to orders for marketplace revenue
    unsubscribers.push(
      onSnapshot(collection(db, 'orders'), (snapshot) => {
        // Reset marketplace
        months.forEach(m => monthlyData[m].marketplace = 0);

        snapshot.docs.forEach(doc => {
          const data = doc.data();
          const date = data.createdAt?.toDate?.() || data.orderDate?.toDate?.();
          if (date && date.getFullYear() === currentYear) {
            const month = months[date.getMonth()];
            monthlyData[month].marketplace += data.total || data.totalAmount || 0;
          }
        });
        updateRevenueData();
      })
    );

    // Listen to caretaker bookings
    unsubscribers.push(
      onSnapshot(collection(db, 'caretaker_bookings'), (snapshot) => {
        // Reset caretakers
        months.forEach(m => monthlyData[m].caretakers = 0);

        snapshot.docs.forEach(doc => {
          const data = doc.data();
          const date = data.createdAt?.toDate?.() || data.bookingDate?.toDate?.();
          if (date && date.getFullYear() === currentYear) {
            const month = months[date.getMonth()];
            monthlyData[month].caretakers += data.amount || data.price || 0;
          }
        });
        updateRevenueData();
      })
    );

    // Listen to payments for general revenue
    unsubscribers.push(
      onSnapshot(collection(db, 'payments'), (snapshot) => {
        snapshot.docs.forEach(doc => {
          const data = doc.data();
          const date = data.timestamp?.toDate?.() || data.createdAt?.toDate?.();
          if (date && date.getFullYear() === currentYear) {
            const month = months[date.getMonth()];
            if (data.type === 'nutrition' || data.category === 'nutrition') {
              monthlyData[month].nutrition += data.amount || 0;
            }
          }
        });
        updateRevenueData();
      })
    );

    return () => unsubscribers.forEach(unsub => unsub());
  }, []);

  return { revenueData, loading };
}

// Real-time performance data (weekly)
export function usePerformanceData() {
  const [performanceData, setPerformanceData] = useState<PerformanceData[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const fetchPerformanceData = async () => {
      try {
        const now = new Date();
        const weeklyData: PerformanceData[] = [];

        for (let i = 4; i >= 0; i--) {
          const weekStart = new Date(now);
          weekStart.setDate(now.getDate() - (i * 7) - 7);
          const weekEnd = new Date(now);
          weekEnd.setDate(now.getDate() - (i * 7));

          let users = 0;
          let consultations = 0;
          let orders = 0;
          let revenue = 0;

          // Count users created in this week
          const usersSnapshot = await getDocs(collection(db, 'users'));
          usersSnapshot.docs.forEach(doc => {
            const data = doc.data();
            const createdAt = data.createdAt?.toDate?.();
            if (createdAt && createdAt >= weekStart && createdAt <= weekEnd) {
              users++;
            }
          });

          // Count bookings in this week
          const bookingsSnapshot = await getDocs(collection(db, 'bookings'));
          bookingsSnapshot.docs.forEach(doc => {
            const data = doc.data();
            const date = data.createdAt?.toDate?.() || data.bookingDate?.toDate?.();
            if (date && date >= weekStart && date <= weekEnd) {
              consultations++;
            }
          });

          // Count orders in this week
          const ordersSnapshot = await getDocs(collection(db, 'orders'));
          ordersSnapshot.docs.forEach(doc => {
            const data = doc.data();
            const date = data.createdAt?.toDate?.();
            if (date && date >= weekStart && date <= weekEnd) {
              orders++;
              revenue += data.total || data.totalAmount || 0;
            }
          });

          // Add plan purchases to revenue
          const plansSnapshot = await getDocs(collection(db, 'purchased_plans'));
          plansSnapshot.docs.forEach(doc => {
            const data = doc.data();
            const date = data.purchaseDate?.toDate?.() || data.createdAt?.toDate?.();
            if (date && date >= weekStart && date <= weekEnd) {
              revenue += data.amount || 0;
            }
          });

          weeklyData.push({
            week: `Week ${5 - i}`,
            users,
            consultations,
            orders,
            revenue,
          });
        }

        setPerformanceData(weeklyData);
        setLoading(false);
      } catch (error) {
        console.error('Error fetching performance data:', error);
        setLoading(false);
      }
    };

    fetchPerformanceData();

    // Set up interval to refresh data every 5 minutes
    const interval = setInterval(fetchPerformanceData, 5 * 60 * 1000);
    return () => clearInterval(interval);
  }, []);

  return { performanceData, loading };
}

// Real-time top services
export function useTopServices() {
  const [services, setServices] = useState<TopService[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onSnapshot(collection(db, 'bookings'), async (snapshot) => {
      const serviceMap: Record<string, { bookings: number; totalRating: number; ratingCount: number; revenue: number }> = {};

      snapshot.docs.forEach(doc => {
        const data = doc.data();
        const serviceName = data.serviceName || data.serviceType || data.consultationType || 'General Consultation';

        if (!serviceMap[serviceName]) {
          serviceMap[serviceName] = { bookings: 0, totalRating: 0, ratingCount: 0, revenue: 0 };
        }

        serviceMap[serviceName].bookings++;
        serviceMap[serviceName].revenue += data.amount || data.fee || 0;

        if (data.rating) {
          serviceMap[serviceName].totalRating += data.rating;
          serviceMap[serviceName].ratingCount++;
        }
      });

      const topServices = Object.entries(serviceMap)
        .map(([name, data]) => ({
          name,
          bookings: data.bookings,
          rating: data.ratingCount > 0 ? Math.round((data.totalRating / data.ratingCount) * 10) / 10 : 4.5,
          revenue: `PKR ${data.revenue.toLocaleString()}`,
        }))
        .sort((a, b) => b.bookings - a.bookings)
        .slice(0, 5);

      setServices(topServices);
      setLoading(false);
    });

    return () => unsubscribe();
  }, []);

  return { services, loading };
}

// Real-time top products
export function useTopProducts() {
  const [products, setProducts] = useState<TopProduct[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onSnapshot(collection(db, 'orders'), async (snapshot) => {
      const productMap: Record<string, { sales: number; revenue: number }> = {};

      snapshot.docs.forEach(doc => {
        const data = doc.data();
        const items = data.items || data.products || [];

        items.forEach((item: any) => {
          const productName = item.name || item.productName || 'Unknown Product';
          const quantity = item.quantity || 1;
          const price = item.price || item.unitPrice || 0;

          if (!productMap[productName]) {
            productMap[productName] = { sales: 0, revenue: 0 };
          }

          productMap[productName].sales += quantity;
          productMap[productName].revenue += price * quantity;
        });
      });

      const topProducts = Object.entries(productMap)
        .map(([name, data]) => ({
          name,
          sales: data.sales,
          revenue: `PKR ${data.revenue.toLocaleString()}`,
        }))
        .sort((a, b) => b.sales - a.sales)
        .slice(0, 5);

      setProducts(topProducts);
      setLoading(false);
    });

    return () => unsubscribe();
  }, []);

  return { products, loading };
}

// Combined analytics hook
export function useAnalytics() {
  const { stats: userStats, loading: usersLoading } = useUserStats();
  const { stats: serviceStats, loading: servicesLoading } = useServiceStats();
  const { revenueData, loading: revenueLoading } = useRevenueData();
  const { performanceData, loading: performanceLoading } = usePerformanceData();
  const { services: topServices, loading: servicesDataLoading } = useTopServices();
  const { products: topProducts, loading: productsLoading } = useTopProducts();

  const loading = usersLoading || servicesLoading || revenueLoading ||
                  performanceLoading || servicesDataLoading || productsLoading;

  // Calculate KPIs
  const kpis = useMemo(() => {
    const totalUsers = userStats.totalUsers;
    const activeSessions = userStats.activeUsersThisWeek;
    const totalBookings = serviceStats.consultations + serviceStats.caretakerServices + serviceStats.nutritionServices;
    const paidUsers = totalBookings; // Approximation
    const conversionRate = totalUsers > 0 ? ((paidUsers / totalUsers) * 100).toFixed(1) : '0';

    return {
      totalUsers: totalUsers.toLocaleString(),
      activeSessions: activeSessions.toLocaleString(),
      conversionRate: `${conversionRate}%`,
      newUsersThisMonth: userStats.newUsersThisMonth.toLocaleString(),
    };
  }, [userStats, serviceStats]);

  // User demographics for pie chart
  const userDemographics = useMemo(() => [
    { segment: 'Mothers', count: userStats.mothers, percentage: userStats.totalUsers > 0 ? Math.round((userStats.mothers / userStats.totalUsers) * 100) : 0 },
    { segment: 'Doctors', count: userStats.doctors, percentage: userStats.totalUsers > 0 ? Math.round((userStats.doctors / userStats.totalUsers) * 100) : 0 },
    { segment: 'Caretakers', count: userStats.caretakers, percentage: userStats.totalUsers > 0 ? Math.round((userStats.caretakers / userStats.totalUsers) * 100) : 0 },
    { segment: 'Nutritionists', count: userStats.nutritionists, percentage: userStats.totalUsers > 0 ? Math.round((userStats.nutritionists / userStats.totalUsers) * 100) : 0 },
    { segment: 'Vendors', count: userStats.vendors, percentage: userStats.totalUsers > 0 ? Math.round((userStats.vendors / userStats.totalUsers) * 100) : 0 },
  ], [userStats]);

  // Service breakdown for pie chart
  const serviceBreakdown = useMemo(() => [
    { name: 'Consultations', value: serviceStats.consultations, color: '#7CB8A5' },
    { name: 'Marketplace', value: serviceStats.marketplace, color: '#9DD4BE' },
    { name: 'Caretaker Services', value: serviceStats.caretakerServices, color: '#A8D5C3' },
    { name: 'Nutrition', value: serviceStats.nutritionServices, color: '#6FA889' },
  ], [serviceStats]);

  return {
    loading,
    kpis,
    userStats,
    serviceStats,
    userDemographics,
    serviceBreakdown,
    revenueData,
    performanceData,
    topServices,
    topProducts,
  };
}
