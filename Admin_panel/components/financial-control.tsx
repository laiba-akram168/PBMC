"use client"

import { useState, useMemo } from "react"
import { Plus, Search, MoreVertical, Download, TrendingUp, DollarSign, CreditCard, AlertCircle, RefreshCw } from "lucide-react"
import { Button } from "@/components/ui/button"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog"
import { DropdownMenu, DropdownMenuContent, DropdownMenuTrigger, DropdownMenuItem } from "@/components/ui/dropdown-menu"
import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer, BarChart, Bar, AreaChart, Area } from "recharts"
import { useTransactions, useDoctorEarnings, useFinancialStats } from "@/hooks/use-financial"
import { useRevenueData } from "@/hooks/use-analytics"

export default function FinancialControl() {
  const { transactions, loading: transactionsLoading } = useTransactions()
  const { earnings, loading: earningsLoading } = useDoctorEarnings()
  const { totalRevenue, totalRefunds, totalPlanSales } = useFinancialStats()
  const { revenueData, loading: revenueLoading } = useRevenueData()

  const [payouts] = useState([
    {
      id: 1,
      vendor: "Health Plus",
      amount: "PKR 524,050",
      date: "2024-03-15",
      status: "Completed",
      method: "Bank Transfer",
    },
    {
      id: 2,
      vendor: "Comfort Care",
      amount: "PKR 389,075",
      date: "2024-03-10",
      status: "Completed",
      method: "Bank Transfer",
    },
    {
      id: 3,
      vendor: "Dr. Fatima Ahmed",
      amount: "PKR 215,000",
      date: "2024-03-08",
      status: "Pending",
      method: "Direct Deposit",
    },
  ])

  const [invoices, setInvoices] = useState([
    {
      id: "INV-001",
      client: "Amina Hassan",
      description: "Monthly Consultation Services",
      amount: "PKR 50,000",
      dueDate: "2024-04-15",
      status: "Paid",
    },
    {
      id: "INV-002",
      client: "Zainab Ali",
      description: "Marketplace Purchases",
      amount: "PKR 14,599",
      dueDate: "2024-04-10",
      status: "Pending",
    },
    {
      id: "INV-003",
      client: "Layla Mohammed",
      description: "Caretaker Services",
      amount: "PKR 75,000",
      dueDate: "2024-04-20",
      status: "Overdue",
    },
  ])

  const [searchTerm, setSearchTerm] = useState("")
  const [dialogOpen, setDialogOpen] = useState(false)
  const [activeTab, setActiveTab] = useState("transactions")

  const getStatusColor = (status: string) => {
    switch (status) {
      case "Completed":
      case "Paid":
        return "bg-green-500/20 text-green-400"
      case "Pending":
        return "bg-yellow-500/20 text-yellow-400"
      case "Overdue":
      case "Failed":
        return "bg-red-500/20 text-red-400"
      default:
        return "bg-gray-500/20 text-gray-400"
    }
  }

  // Calculate financial stats from real-time data
  const stats = useMemo(() => {
    const totalPayout = earnings.reduce((sum, e) => sum + (e.paidAmount || 0), 0)
    const pending = transactions.filter(t => t.status === 'Pending').reduce((sum, t) =>
      sum + parseFloat(t.amount.replace('$', '').replace('PKR', '').replace(/,/g, '').trim()), 0
    )
    const netIncome = totalRevenue - totalPayout - totalRefunds

    return {
      totalRevenue: `PKR ${totalRevenue.toLocaleString()}`,
      totalPayouts: `PKR ${totalPayout.toLocaleString()}`,
      netIncome: `PKR ${netIncome.toLocaleString()}`,
      pendingPayments: `PKR ${pending.toLocaleString()}`
    }
  }, [transactions, earnings, totalRevenue, totalRefunds])

  // Filter transactions based on search term
  const filteredTransactions = useMemo(() => {
    if (!searchTerm) return transactions
    const term = searchTerm.toLowerCase()
    return transactions.filter(t =>
      t.id.toLowerCase().includes(term) ||
      t.description.toLowerCase().includes(term) ||
      t.from.toLowerCase().includes(term) ||
      t.to.toLowerCase().includes(term)
    )
  }, [transactions, searchTerm])

  // Doctor earnings for payouts
  const doctorPayouts = useMemo(() => {
    return earnings.map(e => ({
      id: e.id,
      vendor: e.doctorName,
      amount: `PKR ${e.totalEarnings.toLocaleString()}`,
      pendingAmount: `PKR ${e.pendingAmount.toLocaleString()}`,
      paidAmount: `PKR ${e.paidAmount.toLocaleString()}`,
      date: e.lastPaymentDate || 'N/A',
      status: e.pendingAmount > 0 ? 'Pending' : 'Completed',
      method: 'Bank Transfer',
      transactionCount: e.transactionCount,
    }))
  }, [earnings])

  const loading = transactionsLoading || earningsLoading || revenueLoading

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold text-white">Financial Control</h1>
          <p className="text-[#BFDED0] mt-2">Real-time transactions, payouts, and financial reporting</p>
        </div>
        {loading && (
          <div className="flex items-center gap-2 text-[#BFDED0]">
            <RefreshCw className="w-4 h-4 animate-spin" />
            <span className="text-sm">Updating...</span>
          </div>
        )}
      </div>

      {/* Financial Overview Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card className="bg-[#3D5A4F] border-[#567266]">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-[#BFDED0]">Total Revenue</p>
                <p className="text-2xl font-bold mt-2 text-white">
                  {transactionsLoading ? "..." : stats.totalRevenue}
                </p>
                <p className="text-xs text-[#BFDED0] mt-1">All time</p>
              </div>
              <DollarSign className="w-8 h-8 text-[#7CB8A5]" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-[#3D5A4F] border-[#567266]">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-[#BFDED0]">Total Payouts</p>
                <p className="text-2xl font-bold mt-2 text-white">
                  {earningsLoading ? "..." : stats.totalPayouts}
                </p>
                <p className="text-xs text-[#BFDED0] mt-1">Doctor payments</p>
              </div>
              <CreditCard className="w-8 h-8 text-[#9DD4BE]" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-[#3D5A4F] border-[#567266]">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-[#BFDED0]">Net Income</p>
                <p className="text-2xl font-bold mt-2 text-[#7CB8A5]">
                  {transactionsLoading ? "..." : stats.netIncome}
                </p>
                <p className="text-xs text-[#BFDED0] mt-1">Profit</p>
              </div>
              <TrendingUp className="w-8 h-8 text-[#A8D5C3]" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-[#3D5A4F] border-[#567266]">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-[#BFDED0]">Pending Payments</p>
                <p className="text-2xl font-bold mt-2 text-yellow-400">
                  {transactionsLoading ? "..." : stats.pendingPayments}
                </p>
                <p className="text-xs text-[#BFDED0] mt-1">Awaiting completion</p>
              </div>
              <AlertCircle className="w-8 h-8 text-yellow-400/50" />
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Revenue Chart - Real-time */}
      <Card className="bg-[#3D5A4F] border-[#567266]">
        <CardHeader>
          <CardTitle className="text-white">Revenue Trends (Real-time)</CardTitle>
          <CardDescription className="text-[#BFDED0]">Monthly revenue breakdown by service type from Firebase</CardDescription>
        </CardHeader>
        <CardContent className="h-80">
          {revenueLoading ? (
            <div className="flex items-center justify-center h-full">
              <RefreshCw className="w-6 h-6 animate-spin text-[#7CB8A5]" />
              <span className="ml-2 text-[#BFDED0]">Loading revenue data...</span>
            </div>
          ) : (
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={revenueData}>
                <defs>
                  <linearGradient id="colorConsultations" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#7CB8A5" stopOpacity={0.3} />
                    <stop offset="95%" stopColor="#7CB8A5" stopOpacity={0} />
                  </linearGradient>
                  <linearGradient id="colorMarketplace" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#9DD4BE" stopOpacity={0.3} />
                    <stop offset="95%" stopColor="#9DD4BE" stopOpacity={0} />
                  </linearGradient>
                  <linearGradient id="colorCaretakers" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#A8D5C3" stopOpacity={0.3} />
                    <stop offset="95%" stopColor="#A8D5C3" stopOpacity={0} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="#567266" />
                <XAxis dataKey="month" stroke="#BFDED0" tick={{ fill: '#BFDED0' }} />
                <YAxis stroke="#BFDED0" tick={{ fill: '#BFDED0' }} />
                <Tooltip
                  contentStyle={{
                    backgroundColor: "#2C4A3E",
                    border: "1px solid #567266",
                    borderRadius: "8px",
                    color: "#FFFFFF",
                  }}
                  labelStyle={{ color: "#FFFFFF" }}
                  itemStyle={{ color: "#FFFFFF" }}
                  formatter={(value: number) => [`PKR ${value.toLocaleString()}`, '']}
                />
                <Legend wrapperStyle={{ color: "#BFDED0" }} />
                <Area type="monotone" dataKey="consultations" name="Consultations" stroke="#7CB8A5" fillOpacity={1} fill="url(#colorConsultations)" />
                <Area type="monotone" dataKey="marketplace" name="Marketplace" stroke="#9DD4BE" fillOpacity={1} fill="url(#colorMarketplace)" />
                <Area type="monotone" dataKey="caretakers" name="Caretakers" stroke="#A8D5C3" fillOpacity={1} fill="url(#colorCaretakers)" />
                <Area type="monotone" dataKey="nutrition" name="Nutrition" stroke="#6FA889" fillOpacity={0.5} fill="#6FA889" />
              </AreaChart>
            </ResponsiveContainer>
          )}
        </CardContent>
      </Card>

      {/* Tabs for Different Financial Views */}
      <Card className="bg-[#3D5A4F] border-[#567266]">
        <Tabs defaultValue="transactions" value={activeTab} onValueChange={setActiveTab}>
          <TabsList className="w-full justify-start border-b border-[#567266] bg-transparent p-0 rounded-none">
            <TabsTrigger
              value="transactions"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-[#7CB8A5] text-[#BFDED0] data-[state=active]:text-white"
            >
              Transactions ({transactions.length})
            </TabsTrigger>
            <TabsTrigger
              value="payouts"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-[#7CB8A5] text-[#BFDED0] data-[state=active]:text-white"
            >
              Doctor Payouts ({doctorPayouts.length})
            </TabsTrigger>
            <TabsTrigger
              value="invoices"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-[#7CB8A5] text-[#BFDED0] data-[state=active]:text-white"
            >
              Invoices
            </TabsTrigger>
          </TabsList>

          {/* Transactions Tab */}
          <TabsContent value="transactions" className="space-y-4 p-6">
            <div className="flex items-center justify-between">
              <div className="relative flex-1 max-w-xs">
                <Search className="absolute left-3 top-3 w-4 h-4 text-[#BFDED0]" />
                <input
                  type="text"
                  placeholder="Search transactions..."
                  value={searchTerm}
                  onChange={(e) => setSearchTerm(e.target.value)}
                  className="w-full pl-10 pr-4 py-2 bg-[#2C4A3E] border border-[#567266] rounded-lg text-white placeholder-[#8FA89C] focus:outline-none focus:ring-2 focus:ring-[#7CB8A5]"
                />
              </div>
              <Button variant="outline" size="sm" className="gap-2 ml-4 bg-transparent border-[#567266] text-white hover:bg-[#2C4A3E]">
                <Download className="w-4 h-4" />
                Export
              </Button>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-[#567266] bg-[#2C4A3E]">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">ID</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Type</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Description</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Amount</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">From</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">To</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Date</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Status</th>
                  </tr>
                </thead>
                <tbody>
                  {transactionsLoading ? (
                    <tr>
                      <td colSpan={8} className="px-6 py-8 text-center text-[#BFDED0]">
                        <div className="flex items-center justify-center">
                          <RefreshCw className="w-5 h-5 animate-spin mr-2" />
                          Loading transactions...
                        </div>
                      </td>
                    </tr>
                  ) : filteredTransactions.length === 0 ? (
                    <tr>
                      <td colSpan={8} className="px-6 py-8 text-center text-[#BFDED0]">
                        No transactions found
                      </td>
                    </tr>
                  ) : (
                    filteredTransactions.map((transaction) => (
                      <tr key={transaction.id} className="border-b border-[#567266] hover:bg-[#2C4A3E] transition-colors">
                        <td className="px-6 py-3 text-sm font-medium text-white">{transaction.id.slice(0, 8)}...</td>
                        <td className="px-6 py-3 text-sm text-[#BFDED0]">{transaction.type}</td>
                        <td className="px-6 py-3 text-sm text-white">{transaction.description}</td>
                        <td className="px-6 py-3 text-sm font-semibold text-[#7CB8A5]">{transaction.amount}</td>
                        <td className="px-6 py-3 text-sm text-white">{transaction.from}</td>
                        <td className="px-6 py-3 text-sm text-white">{transaction.to}</td>
                        <td className="px-6 py-3 text-sm text-[#BFDED0]">{transaction.date}</td>
                        <td className="px-6 py-3 text-sm">
                          <span
                            className={`px-3 py-1 rounded-full text-xs font-medium ${getStatusColor(transaction.status)}`}
                          >
                            {transaction.status}
                          </span>
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </TabsContent>

          {/* Payouts Tab - Now shows real doctor earnings */}
          <TabsContent value="payouts" className="space-y-4 p-6">
            <div className="flex items-center justify-between mb-4">
              <h3 className="text-lg font-semibold text-white">Doctor Earnings (Real-time)</h3>
              <Dialog open={dialogOpen} onOpenChange={setDialogOpen}>
                <DialogTrigger asChild>
                  <Button className="gap-2 bg-[#7CB8A5] hover:bg-[#5A9B88] text-white">
                    <Plus className="w-4 h-4" />
                    Process Payout
                  </Button>
                </DialogTrigger>
                <DialogContent className="bg-[#3D5A4F] border-[#567266]">
                  <DialogHeader>
                    <DialogTitle className="text-white">Create Payout</DialogTitle>
                    <DialogDescription className="text-[#BFDED0]">Process a payout to a doctor</DialogDescription>
                  </DialogHeader>
                  <div className="space-y-4 py-4">
                    <div>
                      <label className="text-sm font-medium text-white">Recipient</label>
                      <select className="w-full px-3 py-2 mt-1 bg-[#2C4A3E] border border-[#567266] rounded-md text-white focus:outline-none focus:ring-2 focus:ring-[#7CB8A5]">
                        {doctorPayouts.map(p => (
                          <option key={p.id} value={p.id}>{p.vendor} - Pending: {p.pendingAmount}</option>
                        ))}
                      </select>
                    </div>
                    <div>
                      <label className="text-sm font-medium text-white">Amount</label>
                      <input
                        type="text"
                        placeholder="PKR 0"
                        className="w-full px-3 py-2 mt-1 bg-[#2C4A3E] border border-[#567266] rounded-md text-white placeholder-[#8FA89C] focus:outline-none focus:ring-2 focus:ring-[#7CB8A5]"
                      />
                    </div>
                    <div>
                      <label className="text-sm font-medium text-white">Payment Method</label>
                      <select className="w-full px-3 py-2 mt-1 bg-[#2C4A3E] border border-[#567266] rounded-md text-white focus:outline-none focus:ring-2 focus:ring-[#7CB8A5]">
                        <option>Bank Transfer</option>
                        <option>JazzCash</option>
                        <option>EasyPaisa</option>
                      </select>
                    </div>
                    <div className="flex gap-2 pt-4">
                      <Button variant="outline" onClick={() => setDialogOpen(false)} className="border-[#567266] text-white hover:bg-[#2C4A3E]">
                        Cancel
                      </Button>
                      <Button onClick={() => setDialogOpen(false)} className="bg-[#7CB8A5] hover:bg-[#5A9B88] text-white">
                        Process Payout
                      </Button>
                    </div>
                  </div>
                </DialogContent>
              </Dialog>
            </div>
            {earningsLoading ? (
              <div className="flex items-center justify-center py-12">
                <RefreshCw className="w-6 h-6 animate-spin text-[#7CB8A5]" />
                <span className="ml-2 text-[#BFDED0]">Loading doctor earnings...</span>
              </div>
            ) : doctorPayouts.length === 0 ? (
              <div className="text-center py-12 text-[#BFDED0]">
                No doctor earnings data available
              </div>
            ) : (
              <div className="space-y-3">
                {doctorPayouts.map((payout) => (
                  <Card key={payout.id} className="bg-[#2C4A3E] border-[#567266]">
                    <CardContent className="pt-6">
                      <div className="flex items-center justify-between">
                        <div>
                          <p className="font-semibold text-white">{payout.vendor}</p>
                          <p className="text-sm text-[#BFDED0] mt-1">{payout.method} • {payout.transactionCount} transactions</p>
                        </div>
                        <div className="text-right">
                          <p className="text-lg font-bold text-white">Total: {payout.amount}</p>
                          <div className="flex gap-4 mt-1">
                            <span className="text-sm text-[#7CB8A5]">Paid: {payout.paidAmount}</span>
                            <span className="text-sm text-yellow-400">Pending: {payout.pendingAmount}</span>
                          </div>
                          <span className={`px-3 py-1 rounded-full text-xs font-medium ${getStatusColor(payout.status)}`}>
                            {payout.status}
                          </span>
                          <p className="text-xs text-[#BFDED0] mt-2">Last payment: {payout.date}</p>
                        </div>
                      </div>
                    </CardContent>
                  </Card>
                ))}
              </div>
            )}
          </TabsContent>

          {/* Invoices Tab */}
          <TabsContent value="invoices" className="space-y-4 p-6">
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-[#567266] bg-[#2C4A3E]">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Invoice ID</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Client</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Description</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Amount</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Due Date</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Status</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-white">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {invoices.map((invoice) => (
                    <tr key={invoice.id} className="border-b border-[#567266] hover:bg-[#2C4A3E] transition-colors">
                      <td className="px-6 py-3 text-sm font-medium text-white">{invoice.id}</td>
                      <td className="px-6 py-3 text-sm text-white">{invoice.client}</td>
                      <td className="px-6 py-3 text-sm text-white">{invoice.description}</td>
                      <td className="px-6 py-3 text-sm font-semibold text-[#7CB8A5]">{invoice.amount}</td>
                      <td className="px-6 py-3 text-sm text-[#BFDED0]">{invoice.dueDate}</td>
                      <td className="px-6 py-3 text-sm">
                        <span
                          className={`px-3 py-1 rounded-full text-xs font-medium ${getStatusColor(invoice.status)}`}
                        >
                          {invoice.status}
                        </span>
                      </td>
                      <td className="px-6 py-3 text-sm">
                        <DropdownMenu>
                          <DropdownMenuTrigger asChild>
                            <Button variant="ghost" size="sm" className="text-white hover:bg-[#2C4A3E]">
                              <MoreVertical className="w-4 h-4" />
                            </Button>
                          </DropdownMenuTrigger>
                          <DropdownMenuContent align="end" className="bg-[#3D5A4F] border-[#567266]">
                            <DropdownMenuItem className="text-white hover:bg-[#2C4A3E]">
                              <Download className="w-4 h-4 mr-2" />
                              Download PDF
                            </DropdownMenuItem>
                            <DropdownMenuItem className="text-white hover:bg-[#2C4A3E]">Send Reminder</DropdownMenuItem>
                          </DropdownMenuContent>
                        </DropdownMenu>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </TabsContent>
        </Tabs>
      </Card>

      {/* Revenue Summary */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        <Card className="bg-[#3D5A4F] border-[#567266]">
          <CardContent className="pt-6">
            <h3 className="text-sm font-medium text-[#BFDED0]">Total Plan Sales</h3>
            <p className="text-2xl font-bold text-white mt-2">PKR {totalPlanSales.toLocaleString()}</p>
            <p className="text-xs text-[#7CB8A5] mt-1">From purchased recovery plans</p>
          </CardContent>
        </Card>
        <Card className="bg-[#3D5A4F] border-[#567266]">
          <CardContent className="pt-6">
            <h3 className="text-sm font-medium text-[#BFDED0]">Total Refunds</h3>
            <p className="text-2xl font-bold text-red-400 mt-2">PKR {totalRefunds.toLocaleString()}</p>
            <p className="text-xs text-[#BFDED0] mt-1">Refunded transactions</p>
          </CardContent>
        </Card>
        <Card className="bg-[#3D5A4F] border-[#567266]">
          <CardContent className="pt-6">
            <h3 className="text-sm font-medium text-[#BFDED0]">Transactions</h3>
            <p className="text-2xl font-bold text-white mt-2">{transactions.length}</p>
            <p className="text-xs text-[#7CB8A5] mt-1">Total transactions recorded</p>
          </CardContent>
        </Card>
      </div>
    </div>
  )
}
