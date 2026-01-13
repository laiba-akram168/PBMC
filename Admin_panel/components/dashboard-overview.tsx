"use client"

import { useEffect, useState, useCallback } from "react"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import {
  LineChart,
  Line,
  PieChart,
  Pie,
  Cell,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  Legend,
  ResponsiveContainer,
} from "recharts"
import { collection, getDocs, query, where, orderBy, limit, Timestamp } from 'firebase/firestore'
import { db } from '@/lib/firebase'

interface RevenueData {
  month: string;
  Consultations: number;
  Nutrition: number;
}

interface UserDistribution {
  name: string;
  value: number;
  [key: string]: string | number;
}

interface FirestoreData {
  timestamp?: any;
  createdAt?: any;
  purchaseDate?: any;
  [key: string]: any;
}

interface RecentActivity {
  id: string;
  event: string;
  user: string;
  time: string;
  timestamp: Date;
}

interface CollectionConfig {
  name: string;
  dateField: string;
  eventPrefix: string;
  dataTransform: (data: FirestoreData) => {
    event: string;
    user: string;
  };
}

// Using the actual type from recharts
type PieLabelRenderProps = {
  cx: number;
  cy: number;
  midAngle: number;
  innerRadius: number;
  outerRadius: number;
  percent: number;
  index: number;
  payload: {
    name: string;
    value: number;
  };
}

// Custom pie chart label renderer with white text
const CustomPieLabel = (props: PieLabelRenderProps) => {
  const RADIAN = Math.PI / 180
  const radius = props.outerRadius + 40
  const x = props.cx + radius * Math.cos(-props.midAngle * RADIAN)
  const y = props.cy + radius * Math.sin(-props.midAngle * RADIAN)

  return (
    <text
      x={x}
      y={y}
      fill="#FFFFFF"
      textAnchor={x > props.cx ? 'start' : 'end'}
      dominantBaseline="central"
      fontSize="14"
    >
      {`${props.payload.name}: ${props.payload.value}`}
    </text>
  )
}

export default function DashboardOverview() {
  const [totalUsers, setTotalUsers] = useState(0);
  const [activeUsers, setActiveUsers] = useState(0);
  const [doctors, setDoctors] = useState(0);
  const [pendingDoctors, setPendingDoctors] = useState(0);
  const [caretakers, setCaretakers] = useState(0);
  const [mothers, setMothers] = useState(0);
  const [loading, setLoading] = useState(true);
  const [activityLoading, setActivityLoading] = useState(true);
  const [chartData, setChartData] = useState<RevenueData[]>([]);
  const [userDistributionData, setUserDistributionData] = useState<UserDistribution[]>([]);
  const [recentActivities, setRecentActivities] = useState<RecentActivity[]>([]);
  const [timeRange, setTimeRange] = useState<'24h' | '7d' | '15d'>('24h');
  const [error, setError] = useState<string | null>(null);

  const fetchRecentActivities = async () => {
    const activities: RecentActivity[] = [];
    const now = new Date();
    const startDate = new Date();
    console.log('Fetching activities for time range:', timeRange);
    
    // Set the time range based on selection
    switch (timeRange) {
      case '24h':
        startDate.setHours(startDate.getHours() - 24)
        break
      case '7d':
        startDate.setDate(startDate.getDate() - 7)
        break
      case '15d':
        startDate.setDate(startDate.getDate() - 15)
        break
    }
    
    console.log('Start date:', startDate.toISOString())

    try {
      const collections = [
        {
          name: 'payments',
          dateField: 'timestamp',
          eventPrefix: 'Payment',
          dataTransform: (data: any) => ({
            event: `Payment - ${data.type || 'Transaction'}`,
            user: `${data.userName || 'User'} - $${data.amount}`
          })
        },
        {
          name: 'therapy_requests',
          dateField: 'createdAt',
          eventPrefix: 'Therapy Session',
          dataTransform: (data: any) => ({
            event: `Therapy Session - ${data.status}`,
            user: `${data.motherName || 'Patient'} with Dr. ${data.doctorName || 'Doctor'}`
          })
        },
        {
          name: 'nutrition_chats',
          dateField: 'timestamp',
          eventPrefix: 'Nutrition Chat',
          dataTransform: (data: any) => ({
            event: 'Nutrition Consultation',
            user: `${data.motherName || 'Patient'} - ${data.status || 'Active'}`
          })
        },
        {
          name: 'healthCheckIns',
          dateField: 'timestamp',
          eventPrefix: 'Health Check-in',
          dataTransform: (data: any) => ({
            event: 'Health Check-in',
            user: `${data.motherName || 'Patient'}`
          })
        },
        {
          name: 'recovery_plans',
          dateField: 'createdAt',
          eventPrefix: 'Recovery Plan',
          dataTransform: (data: any) => ({
            event: 'Recovery Plan Created',
            user: `Plan for ${data.motherName || 'Patient'}`
          })
        },
        {
          name: 'plan_revisions',
          dateField: 'timestamp',
          eventPrefix: 'Plan Revision',
          dataTransform: (data: any) => ({
            event: 'Plan Revision',
            user: `Updated by Dr. ${data.doctorName || 'Doctor'}`
          })
        },
        {
          name: 'doctor_feedback',
          dateField: 'timestamp',
          eventPrefix: 'Doctor Feedback',
          dataTransform: (data: any) => ({
            event: 'Doctor Feedback',
            user: `Rating: ${data.rating}/5 - Dr. ${data.doctorName || 'Doctor'}`
          })
        },
        {
          name: 'doctor_earnings',
          dateField: 'timestamp',
          eventPrefix: 'Doctor Earnings',
          dataTransform: (data: any) => ({
            event: 'Doctor Earnings',
            user: `Dr. ${data.doctorName || 'Doctor'} - $${data.amount}`
          })
        },
        {
          name: 'purchased_plans',
          dateField: 'purchaseDate',
          eventPrefix: 'Plan Purchase',
          dataTransform: (data: any) => ({
            event: 'Plan Purchase',
            user: `${data.planName || 'Plan'} - $${data.amount}`
          })
        },
        {
          name: 'job_requests',
          dateField: 'timestamp',
          eventPrefix: 'Job Request',
          dataTransform: (data: any) => ({
            event: 'Job Request',
            user: `${data.caretakerName || 'Caretaker'} - ${data.status}`
          })
        },
        {
          name: 'services',
          dateField: 'createdAt',
          eventPrefix: 'Service',
          dataTransform: (data: any) => ({
            event: 'New Service Added',
            user: `${data.serviceName || 'Service'} - ${data.category || 'General'}`
          })
        }
      ]

      // Fetch data from all collections in parallel
      await Promise.all(collections.map(async (collectionInfo) => {
        const collectionRef = collection(db, collectionInfo.name)
        const collectionQuery = query(
          collectionRef,
          where(collectionInfo.dateField, '>=', Timestamp.fromDate(startDate)),
          orderBy(collectionInfo.dateField, 'desc')
        )
        const snapshot = await getDocs(collectionQuery)
        
        snapshot.forEach(doc => {
          const data = doc.data()
          const transformedData = collectionInfo.dataTransform(data)
          activities.push({
            id: doc.id,
            ...transformedData,
            timestamp: data[collectionInfo.dateField].toDate(),
            time: getTimeAgo(data[collectionInfo.dateField].toDate())
          })
        })
      }))

      // Add specialized queries
      const doctorRegRef = collection(db, 'Doctors')
      const doctorRegQuery = query(
        doctorRegRef,
        where('createdAt', '>=', Timestamp.fromDate(startDate)),
        orderBy('createdAt', 'desc')
      )
      const doctorRegSnap = await getDocs(doctorRegQuery)
      doctorRegSnap.forEach(doc => {
        const data = doc.data()
        activities.push({
          id: doc.id,
          event: 'New Doctor Registration',
          user: data.doctorName || 'New Doctor',
          timestamp: data.createdAt.toDate(),
          time: getTimeAgo(data.createdAt.toDate())
        })
      })

      // Add completed therapy sessions
      const completedTherapyRef = collection(db, 'therapy_requests')
      const completedTherapyQuery = query(
        completedTherapyRef,
        where('status', '==', 'completed'),
        where('endAt', '>=', Timestamp.fromDate(startDate)),
        orderBy('endAt', 'desc')
      )
      const completedTherapySnap = await getDocs(completedTherapyQuery)
      completedTherapySnap.forEach(doc => {
        const data = doc.data()
        activities.push({
          id: doc.id,
          event: 'Consultation Completed',
          user: `Session #${doc.id.slice(-5)}`,
          timestamp: data.endAt.toDate(),
          time: getTimeAgo(data.endAt.toDate())
        })
      })

      // Add caretaker registrations
      const caretakerRegRef = collection(db, 'caretaker_registration')
      const caretakerRegQuery = query(
        caretakerRegRef,
        where('createdAt', '>=', Timestamp.fromDate(startDate)),
        orderBy('createdAt', 'desc')
      )
      const caretakerRegSnap = await getDocs(caretakerRegQuery)
      caretakerRegSnap.forEach(doc => {
        const data = doc.data()
        activities.push({
          id: doc.id,
          event: 'New Caretaker Registration',
          user: data.name || 'New Caretaker',
          timestamp: data.createdAt.toDate(),
          time: getTimeAgo(data.createdAt.toDate())
        })
      })

      // Sort all activities by timestamp
      activities.sort((a, b) => b.timestamp.getTime() - a.timestamp.getTime())

      console.log('Fetched activities count:', activities.length)
      
      // Update state with all activities
      setRecentActivities(activities)
      return activities
    } catch (error) {
      console.error('Error fetching recent activities:', error)
      throw error
    }
  }

  // Helper function to format time ago
  const getTimeAgo = useCallback((date: Date) => {
    const now = new Date();
    const diffInSeconds = Math.floor((now.getTime() - date.getTime()) / 1000);
    
    if (diffInSeconds < 60) return 'just now';
    if (diffInSeconds < 3600) return `${Math.floor(diffInSeconds / 60)} minutes ago`;
    if (diffInSeconds < 86400) return `${Math.floor(diffInSeconds / 3600)} hours ago`;
    return `${Math.floor(diffInSeconds / 86400)} days ago`;
  }, []);

  // Fetch activities when time range changes
  useEffect(() => {
    const fetchActivities = async () => {
      try {
        await fetchRecentActivities();
      } catch (error) {
        console.error('Error fetching activities:', error);
      }
    };
    fetchActivities();
  }, [timeRange]);

  // Initial data load
  useEffect(() => {
    const fetchInitialData = async () => {
      try {
        setLoading(true);
        setError(null);

        // Initialize counters
        let doctorsCount = 0;
        let caretakersCount = 0;
        let mothersCount = 0;
        let activeUsersCount = 0;
        let totalUsersCount = 0;
        
        // Fetch recent activities
        await fetchRecentActivities()

        // Fetch and count doctors from Doctors collection
        const doctorsRef = collection(db, 'Doctors')
        const doctorsSnapshot = await getDocs(doctorsRef)
        doctorsCount = doctorsSnapshot.size
        console.log('Doctors found:', doctorsCount)

        // Count pending doctors
        const pendingDoctorsSnapshot = doctorsSnapshot.docs.filter(
          doc => doc.data().approvalStatus === 'pending'
        )
        setPendingDoctors(pendingDoctorsSnapshot.length)
        console.log('Pending doctors:', pendingDoctorsSnapshot.length)

        // Count active doctors and validate their data
        doctorsSnapshot.docs.forEach(doc => {
          const data = doc.data()
          // Make sure it's actually a doctor's document by checking required fields
          if (data.doctorName || data.speciality || data.qualifications) {
            doctorsCount++
            if (data.isVerified === true || data.verified === true) {
              activeUsersCount++
            }
          }
        })

        // Fetch and count caretakers from caretaker_registration collection
        const caretakersRef = collection(db, 'caretaker_registration')
        const caretakersSnapshot = await getDocs(caretakersRef)
        caretakersCount = caretakersSnapshot.docs.filter(doc => {
          const data = doc.data()
          // Verify it's a valid caretaker document
          return data.name || data.experience || data.skills
        }).length
        console.log('Caretakers found:', caretakersCount)

        // Count active caretakers
        caretakersSnapshot.docs.forEach(doc => {
          const data = doc.data()
          if (data.name && (data.verified === true || data.profileCompleted === true)) {
            activeUsersCount++
          }
        })

        // Fetch and count mothers from Users collection
        const mothersRef = collection(db, 'users')  // Changed to lowercase 'users'
        // Query for both possible role field names and values
        const mothersSnapshot = await getDocs(mothersRef)
        mothersCount = mothersSnapshot.docs.filter(doc => {
          const data = doc.data()
          const userRole = (
            data.role || 
            data.userType || 
            data.type || 
            data.userRole || 
            ''
          ).toLowerCase()
          
          // Check for various possible mother role values
          return userRole.includes('mother') || userRole.includes('mom') || userRole === 'parent'
        }).length
        console.log('Mothers found:', mothersCount)

        // Calculate total users
        totalUsersCount = doctorsCount + caretakersCount + mothersCount

        // Fetch therapy requests (consultations) data for last 6 months
        const now = new Date()
        const sixMonthsAgo = new Date(now.getFullYear(), now.getMonth() - 5, 1)
        const therapyRequestsRef = collection(db, 'therapy_requests')
        const therapyRequestsQuery = query(
          therapyRequestsRef,
          where('createdAt', '>=', Timestamp.fromDate(sixMonthsAgo)),
          orderBy('createdAt', 'asc')
        )
        const therapyRequestsSnapshot = await getDocs(therapyRequestsQuery)
        
        // Process revenue data
        const monthlyData = new Map<string, RevenueData>()
        
        // Initialize data for last 6 months
        for (let i = 0; i < 6; i++) {
          const date = new Date(now.getFullYear(), now.getMonth() - i, 1)
          const monthKey = date.toLocaleString('default', { month: 'short' })
          monthlyData.set(monthKey, {
            month: monthKey,
            Consultations: 0,
            Nutrition: 0
          })
        }

        therapyRequestsSnapshot.docs.forEach(doc => {
          const data = doc.data()
          const date = data.createdAt.toDate()
          const monthKey = date.toLocaleString('default', { month: 'short' })
          
          const monthData = monthlyData.get(monthKey)
          if (monthData) {
            // Add consultation fee to monthly total
            if (data.fee) {
              monthData.Consultations += Number(data.fee)
            }
          }
        })

        // Fetch nutrition diet plans data for last 6 months
        const nutritionRequestsRef = collection(db, 'nutrition-diet-plans')
        const nutritionRequestsQuery = query(
          nutritionRequestsRef,
          where('createdAt', '>=', Timestamp.fromDate(sixMonthsAgo)),
          orderBy('createdAt', 'asc')
        )
        const nutritionRequestsSnapshot = await getDocs(nutritionRequestsQuery)

        nutritionRequestsSnapshot.docs.forEach(doc => {
          const data = doc.data()
          const date = data.createdAt.toDate()
          const monthKey = date.toLocaleString('default', { month: 'short' })
          
          const monthData = monthlyData.get(monthKey)
          if (monthData) {
            // Add nutrition plan fee to monthly total
            if (data.fee) {
              monthData.Nutrition += Number(data.fee)
            }
          }
        })

        const revenueChartData: RevenueData[] = Array.from(monthlyData.values()).reverse()
        const userDistribution: UserDistribution[] = [
          { name: "Mothers", value: mothersCount },
          { name: "Doctors", value: doctorsCount },
          { name: "Caretakers", value: caretakersCount }
        ]

        // Update all states
        setTotalUsers(totalUsersCount)
        setActiveUsers(activeUsersCount)
        setDoctors(doctorsCount)
        setCaretakers(caretakersCount)
        setMothers(mothersCount)
        setChartData(revenueChartData)
        setUserDistributionData(userDistribution)
        setLoading(false)
      } catch (error) {
        console.error('Error fetching data:', error)
        setLoading(false)
      }
    }

    fetchInitialData();
  }, [])

    const stats = [
    { label: "Total Users", value: totalUsers, change: "Total registered users", status: "positive" },
    { label: "Active", value: activeUsers, change: "Currently active users", status: "positive" },
    { label: "Mothers", value: mothers, change: "Registered mothers", status: "positive" },
    { label: "Doctors", value: doctors, change: "Registered doctors", status: "positive" },
    { label: "Pending Doctors", value: pendingDoctors, change: "Awaiting approval", status: "warning" }
  ]

  const colors = ["#7CB8A5", "#9DD4BE", "#A8D5C3", "#6FA889", "#5A9B88"]

  return (
    <div className="space-y-8">
      {/* Stats Grid */}
      <div className="grid grid-cols-1 md:grid-cols-3 lg:grid-cols-5 gap-4">
        {stats.map((stat, index) => {
          return (
            <Card key={stat.label} className="bg-card border-border">
              <CardHeader className="pb-3">
                <CardTitle className="text-sm font-medium" style={{ color: '#FFFFFF !important' }}>{stat.label}</CardTitle>
              </CardHeader>
              <CardContent>
                <div className="flex items-end justify-between">
                  <div>
                    <p className="text-4xl font-bold" style={{ color: '#FFFFFF !important' }}>
                      {stat.value}
                    </p>
                    <p className="text-xs mt-1" style={{ color: '#FFFFFF !important' }}>
                      {stat.change}
                    </p>
                  </div>
                </div>
              </CardContent>
            </Card>
          )
        })}
      </div>

      {/* Charts Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Revenue Chart */}
        <Card className="lg:col-span-2 bg-card border-border">
          <CardHeader>
            <CardTitle style={{ color: '#FFFFFF !important' }}>Revenue Trends</CardTitle>
            <CardDescription style={{ color: '#FFFFFF !important' }}>Last 6 months by service category</CardDescription>
          </CardHeader>
          <CardContent className="h-80">
            <ResponsiveContainer width="100%" height="100%">
                <LineChart data={chartData}>
                <CartesianGrid strokeDasharray="3 3" stroke="#567266" />
                <XAxis dataKey="month" stroke="#FFFFFF" />
                <YAxis stroke="#FFFFFF" />
                <Tooltip
                  contentStyle={{
                    backgroundColor: "#3D5A4F",
                    border: "1px solid #567266",
                    borderRadius: "8px",
                    color: "#FFFFFF"
                  }}
                  cursor={{ stroke: "#7CB8A5" }}
                />
                <Legend wrapperStyle={{ color: '#FFFFFF' }} />
                <Line
                  type="monotone"
                  dataKey="Consultations"
                  name="Consultation Fees"
                  stroke="#7CB8A5"
                  strokeWidth={2}
                  dot={false}
                />
                <Line
                  type="monotone"
                  dataKey="Nutrition"
                  name="Nutrition Diet Plans"
                  stroke="#9DD4BE"
                  strokeWidth={2}
                  dot={false}
                />
              </LineChart>
            </ResponsiveContainer>
          </CardContent>
        </Card>

        {/* User Distribution */}
        <Card className="bg-card border-border">
          <CardHeader>
            <CardTitle style={{ color: '#FFFFFF !important' }}>User Distribution</CardTitle>
            <CardDescription style={{ color: '#FFFFFF !important' }}>Active users by category</CardDescription>
          </CardHeader>
          <CardContent className="h-80">
            <ResponsiveContainer width="100%" height="100%">
              <PieChart>
                <Pie
                  data={userDistributionData}
                  cx="50%"
                  cy="50%"
                  labelLine={false}
                  label={CustomPieLabel}
                  outerRadius={80}
                  fill="#8884d8"
                  dataKey="value"
                >
                  {userDistributionData.map((entry: UserDistribution, index: number) => (
                    <Cell key={`cell-${index}`} fill={colors[index % colors.length]} />
                  ))}
                </Pie>
                <Tooltip
                  contentStyle={{
                    backgroundColor: "#3D5A4F",
                    border: "1px solid #567266",
                    borderRadius: "8px",
                    color: "#FFFFFF"
                  }}
                />
              </PieChart>
            </ResponsiveContainer>
          </CardContent>
        </Card>
      </div>

      {/* Recent Activity */}
      <Card className="bg-card border-border">
        <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
          <div>
            <CardTitle style={{ color: '#FFFFFF !important' }}>Recent Activity</CardTitle>
            <CardDescription className="!text-white">Latest system events and transactions</CardDescription>
          </div>
          <div className="flex items-center gap-2">
            <span className="text-sm !text-white">Show:</span>
            <div className="flex gap-1 bg-secondary/20 p-1 rounded-lg">
              <button
                onClick={() => setTimeRange('24h')}
                className={`px-3 py-1 rounded-md text-sm font-medium transition-colors ${
                  timeRange === '24h'
                    ? 'bg-primary text-primary-foreground shadow-sm'
                    : 'text-muted-foreground hover:bg-secondary/50'
                }`}
              >
                24h
              </button>
              <button
                onClick={() => setTimeRange('7d')}
                className={`px-3 py-1 rounded-md text-sm font-medium transition-colors ${
                  timeRange === '7d'
                    ? 'bg-primary text-primary-foreground shadow-sm'
                    : 'text-muted-foreground hover:bg-secondary/50'
                }`}
              >
                7d
              </button>
              <button
                onClick={() => setTimeRange('15d')}
                className={`px-3 py-1 rounded-md text-sm font-medium transition-colors ${
                  timeRange === '15d'
                    ? 'bg-primary text-primary-foreground shadow-sm'
                    : 'text-muted-foreground hover:bg-secondary/50'
                }`}
              >
                15d
              </button>
            </div>
          </div>
        </CardHeader>
        <CardContent>
          <div className="space-y-4">
            {loading ? (
              <div className="text-center py-4" style={{ color: '#FFFFFF !important' }}>Loading activities...</div>
            ) : recentActivities.length === 0 ? (
              <div className="text-center py-4" style={{ color: '#FFFFFF !important' }}>No recent activities</div>
            ) : (
              recentActivities.map((activity) => (
                <div key={activity.id} className="flex items-center justify-between py-3 border-b border-border last:border-0">
                  <div className="flex items-start space-x-4">
                    {/* Activity Icon */}
                    <div className={`p-2 rounded-full ${
                      activity.event.toLowerCase().includes('payment') ||
                      activity.event.toLowerCase().includes('earnings') ||
                      activity.event.toLowerCase().includes('purchase')
                        ? 'bg-secondary/20 text-secondary'
                        : activity.event.toLowerCase().includes('therapy') ||
                          activity.event.toLowerCase().includes('consultation')
                        ? 'bg-primary/20 text-primary'
                        : activity.event.toLowerCase().includes('plan') ||
                          activity.event.toLowerCase().includes('revision')
                        ? 'bg-accent/20 text-accent'
                        : activity.event.toLowerCase().includes('feedback') ||
                          activity.event.toLowerCase().includes('rating')
                        ? 'bg-primary/20 text-primary'
                        : activity.event.toLowerCase().includes('health') ||
                          activity.event.toLowerCase().includes('check')
                        ? 'bg-secondary/20 text-secondary'
                        : 'bg-muted/50 text-muted-foreground'
                    }`}>
                      {activity.event.toLowerCase().includes('payment') || 
                       activity.event.toLowerCase().includes('earnings') ||
                       activity.event.toLowerCase().includes('purchase') ? (
                        <svg className="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 8c-1.657 0-3 .895-3 2s1.343 2 3 2 3 .895 3 2-1.343 2-3 2m0-8c1.11 0 2.08.402 2.599 1M12 8V7m0 1v8m0 0v1m0-1c-1.11 0-2.08-.402-2.599-1M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
                        </svg>
                      ) : activity.event.toLowerCase().includes('therapy') ||
                         activity.event.toLowerCase().includes('consultation') ? (
                        <svg className="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M8 10h.01M12 10h.01M16 10h.01M9 16H5a2 2 0 01-2-2V6a2 2 0 012-2h14a2 2 0 012 2v8a2 2 0 01-2 2h-5l-5 5v-5z" />
                        </svg>
                      ) : activity.event.toLowerCase().includes('plan') ||
                         activity.event.toLowerCase().includes('revision') ? (
                        <svg className="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2" />
                        </svg>
                      ) : activity.event.toLowerCase().includes('feedback') ||
                         activity.event.toLowerCase().includes('rating') ? (
                        <svg className="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M11.049 2.927c.3-.921 1.603-.921 1.902 0l1.519 4.674a1 1 0 00.95.69h4.915c.969 0 1.371 1.24.588 1.81l-3.976 2.888a1 1 0 00-.363 1.118l1.518 4.674c.3.922-.755 1.688-1.538 1.118l-3.976-2.888a1 1 0 00-1.176 0l-3.976 2.888c-.783.57-1.838-.197-1.538-1.118l1.518-4.674a1 1 0 00-.363-1.118l-3.976-2.888c-.784-.57-.38-1.81.588-1.81h4.914a1 1 0 00.951-.69l1.519-4.674z" />
                        </svg>
                      ) : activity.event.toLowerCase().includes('health') ||
                         activity.event.toLowerCase().includes('check') ? (
                        <svg className="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" />
                        </svg>
                      ) : (
                        <svg className="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
                        </svg>
                      )}
                    </div>
                    
                    <div>
                      <p className="text-sm font-medium !text-white">{activity.event}</p>
                      <p className="text-xs !text-white">{activity.user}</p>
                    </div>
                  </div>
                  
                  <div className="text-right">
                    <p className="text-xs !text-white">{activity.time}</p>
                    {activity.event.toLowerCase().includes('payment') && (
                      <p className="text-xs font-medium !text-white">
                        {activity.user.split('$')[1]}
                      </p>
                    )}
                  </div>
                </div>
              ))
            )}
          </div>
        </CardContent>
      </Card>
    </div>
  )
}
