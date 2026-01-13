"use client"

import { useState, useMemo } from "react"
import { Plus, Search, MoreVertical, Download, TrendingUp, DollarSign, CreditCard, AlertCircle } from "lucide-react"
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
import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from "recharts"
import { useTransactions, useDoctorEarnings, useFinancialStats } from "@/hooks/use-financial"

export default function FinancialControl() {
  const { transactions, loading: transactionsLoading } = useTransactions()
  const { earnings, loading: earningsLoading } = useDoctorEarnings()
  const { totalRevenue, totalRefunds } = useFinancialStats()

  const [payouts] = useState([
    {
      id: 1,
      vendor: "Health Plus",
      amount: "$5,240.50",
      date: "2024-03-15",
      status: "Completed",
      method: "Bank Transfer",
    },
    {
      id: 2,
      vendor: "Comfort Care",
      amount: "$3,890.75",
      date: "2024-03-10",
      status: "Completed",
      method: "Bank Transfer",
    },
    {
      id: 3,
      vendor: "Dr. Fatima Ahmed",
      amount: "$2,150.00",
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
      amount: "$500.00",
      dueDate: "2024-04-15",
      status: "Paid",
    },
    {
      id: "INV-002",
      client: "Zainab Ali",
      description: "Marketplace Purchases",
      amount: "$145.99",
      dueDate: "2024-04-10",
      status: "Pending",
    },
    {
      id: "INV-003",
      client: "Layla Mohammed",
      description: "Caretaker Services",
      amount: "$750.00",
      dueDate: "2024-04-20",
      status: "Overdue",
    },
  ])

  const revenueData = [
    { month: "Jan", consultations: 4500, marketplace: 2400, caretakers: 2400, nutrition: 1800 },
    { month: "Feb", consultations: 3200, marketplace: 1398, caretakers: 2210, nutrition: 1500 },
    { month: "Mar", consultations: 5200, marketplace: 9800, caretakers: 2290, nutrition: 2100 },
    { month: "Apr", consultations: 4780, marketplace: 3908, caretakers: 2000, nutrition: 1800 },
    { month: "May", consultations: 3890, marketplace: 4800, caretakers: 2181, nutrition: 2200 },
    { month: "Jun", consultations: 5390, marketplace: 3800, caretakers: 2500, nutrition: 2400 },
  ]

  const [searchTerm, setSearchTerm] = useState("")
  const [dialogOpen, setDialogOpen] = useState(false)
  const [activeTab, setActiveTab] = useState("transactions")

  const getStatusColor = (status: string) => {
    switch (status) {
      case "Completed":
      case "Paid":
        return "bg-green-500/20 text-green-500"
      case "Pending":
        return "bg-yellow-500/20 text-yellow-500"
      case "Overdue":
      case "Failed":
        return "bg-red-500/20 text-red-500"
      default:
        return "bg-gray-500/20 text-gray-500"
    }
  }

  // Calculate financial stats from real-time data
  const stats = useMemo(() => {
    const totalPayout = earnings.reduce((sum, e) => sum + (e.paidAmount || 0), 0)
    const pending = transactions.filter(t => t.status === 'Pending').reduce((sum, t) =>
      sum + parseFloat(t.amount.replace('$', '').replace(/,/g, '')), 0
    )
    const netIncome = totalRevenue - totalPayout - totalRefunds

    return {
      totalRevenue: `PKR ${totalRevenue.toFixed(2)}`,
      totalPayouts: `PKR ${totalPayout.toFixed(2)}`,
      netIncome: `PKR ${netIncome.toFixed(2)}`,
      pendingPayments: `PKR ${pending.toFixed(2)}`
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

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-3xl font-bold text-foreground">Financial Control</h1>
        <p className="text-muted-foreground mt-2">Manage transactions, payouts, and financial reporting</p>
      </div>

      {/* Financial Overview Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground">Total Revenue</p>
                <p className="text-2xl font-bold mt-2" style={{ color: '#FFFFFF !important' }}>
                  {transactionsLoading ? "..." : stats.totalRevenue}
                </p>
                <p className="text-xs text-muted-foreground mt-1">All time</p>
              </div>
              <DollarSign className="w-8 h-8 text-secondary/20" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground">Total Payouts</p>
                <p className="text-2xl font-bold mt-2" style={{ color: '#FFFFFF !important' }}>
                  {earningsLoading ? "..." : stats.totalPayouts}
                </p>
                <p className="text-xs text-muted-foreground mt-1">Doctor payments</p>
              </div>
              <CreditCard className="w-8 h-8 text-primary/20" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground">Net Income</p>
                <p className="text-2xl font-bold mt-2" style={{ color: '#FFFFFF !important' }}>
                  {transactionsLoading ? "..." : stats.netIncome}
                </p>
                <p className="text-xs text-muted-foreground mt-1">Profit</p>
              </div>
              <TrendingUp className="w-8 h-8 text-accent/20" />
            </div>
          </CardContent>
        </Card>
        <Card className="bg-card border-border">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground">Pending Payments</p>
                <p className="text-2xl font-bold mt-2" style={{ color: '#FFFFFF !important' }}>
                  {transactionsLoading ? "..." : stats.pendingPayments}
                </p>
                <p className="text-xs text-muted-foreground mt-1">Awaiting completion</p>
              </div>
              <AlertCircle className="w-8 h-8 text-primary/20" />
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Revenue Chart */}
      <Card className="bg-card border-border">
        <CardHeader>
          <CardTitle>Revenue Trends</CardTitle>
          <CardDescription>Monthly revenue breakdown by service type</CardDescription>
        </CardHeader>
        <CardContent className="h-80">
          <ResponsiveContainer width="100%" height="100%">
            <LineChart data={revenueData}>
              <CartesianGrid strokeDasharray="3 3" stroke="#567266" />
              <XAxis dataKey="month" stroke="#BFDED0" />
              <YAxis stroke="#BFDED0" />
              <Tooltip
                contentStyle={{
                  backgroundColor: "#3D5A4F",
                  border: "1px solid #567266",
                  borderRadius: "8px",
                }}
                cursor={{ stroke: "#7CB8A5" }}
              />
              <Legend />
              <Line type="monotone" dataKey="consultations" stroke="#7CB8A5" strokeWidth={2} />
              <Line type="monotone" dataKey="marketplace" stroke="#9DD4BE" strokeWidth={2} />
              <Line type="monotone" dataKey="caretakers" stroke="#A8D5C3" strokeWidth={2} />
              <Line type="monotone" dataKey="nutrition" stroke="#6FA889" strokeWidth={2} />
            </LineChart>
          </ResponsiveContainer>
        </CardContent>
      </Card>

      {/* Tabs for Different Financial Views */}
      <Card className="bg-card border-border">
        <Tabs defaultValue="transactions" value={activeTab} onValueChange={setActiveTab}>
          <TabsList className="w-full justify-start border-b border-border bg-transparent p-0 rounded-none">
            <TabsTrigger
              value="transactions"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Transactions
            </TabsTrigger>
            <TabsTrigger
              value="payouts"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Payouts
            </TabsTrigger>
            <TabsTrigger
              value="invoices"
              className="rounded-none border-b-2 border-transparent data-[state=active]:border-accent"
            >
              Invoices
            </TabsTrigger>
          </TabsList>

          {/* Transactions Tab */}
          <TabsContent value="transactions" className="space-y-4 p-6">
            <div className="flex items-center justify-between">
              <div className="relative flex-1 max-w-xs">
                <Search className="absolute left-3 top-3 w-4 h-4 text-muted-foreground" />
                <input
                  type="text"
                  placeholder="Search transactions..."
                  value={searchTerm}
                  onChange={(e) => setSearchTerm(e.target.value)}
                  className="w-full pl-10 pr-4 py-2 bg-background border border-border rounded-lg text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                />
              </div>
              <Button variant="outline" size="sm" className="gap-2 ml-4 bg-transparent">
                <Download className="w-4 h-4" />
                Export
              </Button>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-border bg-muted/50">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">ID</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Type</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Description</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Amount</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">From</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">To</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Date</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Status</th>
                  </tr>
                </thead>
                <tbody>
                  {transactionsLoading ? (
                    <tr>
                      <td colSpan={8} className="px-6 py-8 text-center text-muted-foreground">
                        Loading transactions...
                      </td>
                    </tr>
                  ) : filteredTransactions.length === 0 ? (
                    <tr>
                      <td colSpan={8} className="px-6 py-8 text-center text-muted-foreground">
                        No transactions found
                      </td>
                    </tr>
                  ) : (
                    filteredTransactions.map((transaction) => (
                      <tr key={transaction.id} className="border-b border-border hover:bg-muted/50 transition-colors">
                        <td className="px-6 py-3 text-sm font-medium text-foreground">{transaction.id}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{transaction.type}</td>
                        <td className="px-6 py-3 text-sm text-foreground">{transaction.description}</td>
                        <td className="px-6 py-3 text-sm font-semibold text-foreground">{transaction.amount}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{transaction.from}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{transaction.to}</td>
                        <td className="px-6 py-3 text-sm text-muted-foreground">{transaction.date}</td>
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

          {/* Payouts Tab */}
          <TabsContent value="payouts" className="space-y-4 p-6">
            <div className="flex items-center justify-between mb-4">
              <div />
              <Dialog open={dialogOpen} onOpenChange={setDialogOpen}>
                <DialogTrigger asChild>
                  <Button className="gap-2">
                    <Plus className="w-4 h-4" />
                    New Payout
                  </Button>
                </DialogTrigger>
                <DialogContent className="bg-card border-border">
                  <DialogHeader>
                    <DialogTitle>Create Payout</DialogTitle>
                    <DialogDescription>Process a payout to vendor or service provider</DialogDescription>
                  </DialogHeader>
                  <div className="space-y-4 py-4">
                    <div>
                      <label className="text-sm font-medium text-foreground">Recipient</label>
                      <select className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground focus:outline-none focus:ring-2 focus:ring-accent">
                        <option>Health Plus</option>
                        <option>Comfort Care</option>
                        <option>Dr. Fatima Ahmed</option>
                      </select>
                    </div>
                    <div>
                      <label className="text-sm font-medium text-foreground">Amount</label>
                      <input
                        type="text"
                        placeholder="$0.00"
                        className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground placeholder-muted-foreground focus:outline-none focus:ring-2 focus:ring-accent"
                      />
                    </div>
                    <div>
                      <label className="text-sm font-medium text-foreground">Payment Method</label>
                      <select className="w-full px-3 py-2 mt-1 bg-background border border-border rounded-md text-foreground focus:outline-none focus:ring-2 focus:ring-accent">
                        <option>Bank Transfer</option>
                        <option>Direct Deposit</option>
                        <option>Check</option>
                      </select>
                    </div>
                    <div className="flex gap-2 pt-4">
                      <Button variant="outline" onClick={() => setDialogOpen(false)}>
                        Cancel
                      </Button>
                      <Button onClick={() => setDialogOpen(false)}>Process Payout</Button>
                    </div>
                  </div>
                </DialogContent>
              </Dialog>
            </div>
            <div className="space-y-3">
              {payouts.map((payout) => (
                <Card key={payout.id} className="bg-background border-border">
                  <CardContent className="pt-6">
                    <div className="flex items-center justify-between">
                      <div>
                        <p className="font-semibold text-foreground">{payout.vendor}</p>
                        <p className="text-sm text-muted-foreground mt-1">{payout.method}</p>
                      </div>
                      <div className="text-right">
                        <p className="text-lg font-bold text-foreground">{payout.amount}</p>
                        <span className={`px-3 py-1 rounded-full text-xs font-medium ${getStatusColor(payout.status)}`}>
                          {payout.status}
                        </span>
                        <p className="text-xs text-muted-foreground mt-2">{payout.date}</p>
                      </div>
                    </div>
                  </CardContent>
                </Card>
              ))}
            </div>
          </TabsContent>

          {/* Invoices Tab */}
          <TabsContent value="invoices" className="space-y-4 p-6">
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-border bg-muted/50">
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Invoice ID</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Client</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Description</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Amount</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Due Date</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Status</th>
                    <th className="px-6 py-3 text-left text-sm font-semibold text-foreground">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {invoices.map((invoice) => (
                    <tr key={invoice.id} className="border-b border-border hover:bg-muted/50 transition-colors">
                      <td className="px-6 py-3 text-sm font-medium text-foreground">{invoice.id}</td>
                      <td className="px-6 py-3 text-sm text-muted-foreground">{invoice.client}</td>
                      <td className="px-6 py-3 text-sm text-foreground">{invoice.description}</td>
                      <td className="px-6 py-3 text-sm font-semibold text-foreground">{invoice.amount}</td>
                      <td className="px-6 py-3 text-sm text-muted-foreground">{invoice.dueDate}</td>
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
                            <Button variant="ghost" size="sm">
                              <MoreVertical className="w-4 h-4" />
                            </Button>
                          </DropdownMenuTrigger>
                          <DropdownMenuContent align="end" className="bg-card border-border">
                            <DropdownMenuItem className="text-foreground">
                              <Download className="w-4 h-4 mr-2" />
                              Download PDF
                            </DropdownMenuItem>
                            <DropdownMenuItem className="text-foreground">Send Reminder</DropdownMenuItem>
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
    </div>
  )
}
