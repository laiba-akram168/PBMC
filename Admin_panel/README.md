# PBMC Admin Panel

Admin dashboard for Post Birth Mother Care (PBMC) application with real-time Firebase integration.

## Features

- **User Management**: View, create, edit, and manage users (Mothers, Doctors, Caretakers, Nutritionists, Vendors, Admins)
- **Service Management**: Monitor and manage consultations, appointments, caretakers, and nutritionists
- **Marketplace Management**: Track products, orders, and vendors
- **Financial Control**: View transactions, doctor earnings, and financial statistics
- **Analytics Dashboard**: Real-time analytics and insights
- **Real-time Data**: All data syncs in real-time with Firebase Firestore

## Tech Stack

- **Framework**: Next.js 16 (React 19)
- **UI Components**: Radix UI + Tailwind CSS
- **Database**: Firebase Firestore
- **Notifications**: Sonner (Toast notifications)
- **Charts**: Recharts
- **Type Safety**: TypeScript

## Firebase Collections Used

The admin panel integrates with the following Firebase collections:

- `users` - All user accounts
- `Doctors` - Doctor profiles
- `psychiatrist` - Nutritionist/psychiatrist profiles
- `appointments` - Appointment bookings
- `purchased_plans` - Plan purchases
- `doctor_earnings` - Doctor earnings and transactions
- `products` - Marketplace products (optional)
- `orders` - Marketplace orders (optional)

## Getting Started

### Prerequisites

- Node.js 18+ installed
- npm or pnpm package manager
- Access to Firebase project (pbmc-fd391)

### Installation

1. Navigate to the Admin_panel directory:
```bash
cd Admin_panel
```

2. Install dependencies:
```bash
npm install --legacy-peer-deps
# or
pnpm install
```

### Running the Development Server

```bash
npm run dev
# or
pnpm dev
```

Open [http://localhost:3000](http://localhost:3000) in your browser.

### Building for Production

```bash
npm run build
npm start
```

## Project Structure

```
Admin_panel/
├── app/                      # Next.js app directory
│   ├── page.tsx             # Dashboard home
│   ├── users/               # User management page
│   ├── services/            # Services management page
│   ├── marketplace/         # Marketplace page
│   ├── financial/           # Financial control page
│   └── analytics/           # Analytics page
├── components/              # React components
│   ├── user-management.tsx
│   ├── service-management.tsx
│   ├── marketplace-management.tsx
│   ├── financial-control.tsx
│   ├── analytics-dashboard.tsx
│   └── ui/                  # Reusable UI components
├── hooks/                   # Custom React hooks
│   ├── use-users.ts         # User data hook
│   ├── use-services.ts      # Services data hooks
│   ├── use-marketplace.ts   # Marketplace data hooks
│   └── use-financial.ts     # Financial data hooks
├── lib/
│   ├── firebase.ts          # Firebase configuration
│   └── utils.ts             # Utility functions
└── styles/
    └── globals.css          # Global styles
```

## Firebase Configuration

The Firebase configuration is located in `lib/firebase.ts` and uses the web credentials from your Firebase project:

- Project ID: `pbmc-fd391`
- Auth Domain: `pbmc-fd391.firebaseapp.com`
- Storage Bucket: `pbmc-fd391.firebasestorage.app`

## Available Hooks

### User Management
- `useUsers()` - Fetch and manage users
  - Returns: `{ users, loading, error, updateUser, deleteUser, createUser }`

### Services
- `useAppointments()` - Fetch appointments/consultations
- `useDoctors()` - Fetch doctors
- `useNutritionists()` - Fetch nutritionists
- `useCaretakers()` - Fetch caretakers

### Marketplace
- `useProducts()` - Fetch products
- `useOrders()` - Fetch orders
- `useVendors()` - Fetch vendors

### Financial
- `useTransactions()` - Fetch all transactions
- `useDoctorEarnings()` - Fetch doctor earnings
- `usePurchasedPlans()` - Fetch purchased plans
- `useFinancialStats()` - Get financial statistics

## Features by Page

### User Management (`/users`)
- View all users in a searchable table
- Filter users by name, email, or role
- View statistics by role (Total Users, Active, Doctors, Caretakers, Vendors)
- Create new users
- Edit existing users
- Activate/Deactivate user accounts
- Delete users
- Real-time updates

### Service Management (`/services`)
- **Consultations Tab**: View and manage all appointments
- **Caretakers Tab**: View caretaker profiles and availability
- **Nutritionists Tab**: View nutritionist profiles
- Statistics: Total consultations, active caretakers, nutritionists, active bookings
- Real-time status updates

### Marketplace Management (`/marketplace`)
- View products with stock levels
- Monitor product sales and ratings
- Manage vendors
- Track orders
- Real-time inventory updates

### Financial Control (`/financial`)
- View all transactions (payments, refunds, commissions)
- Monitor doctor earnings
- Track plan purchases
- Revenue analytics and charts
- Export financial reports

### Analytics Dashboard (`/analytics`)
- Real-time metrics and KPIs
- User growth charts
- Revenue trends
- Service utilization statistics
- Platform health monitoring

## CRUD Operations

### Creating Users
1. Click "Add User" button
2. Fill in name, email, and select role
3. Click "Create User"
4. User is immediately synced to Firebase

### Editing Users
1. Click the menu icon (⋮) next to a user
2. Select "Edit"
3. Modify details
4. Click "Save Changes"

### Activating/Deactivating Users
1. Click the menu icon (⋮) next to a user
2. Select "Activate" or "Deactivate"
3. Status updates instantly

### Deleting Users
1. Click the menu icon (⋮) next to a user
2. Select "Delete"
3. User is removed from Firebase

## Real-time Features

All data automatically updates in real-time when changes occur in Firebase:
- New users appear instantly
- Appointment statuses update live
- Financial transactions sync immediately
- Statistics refresh automatically

## Security Considerations

- Firebase Security Rules should be configured to restrict admin panel access
- Implement authentication before deploying to production
- Consider role-based access control (RBAC) for different admin levels
- Use environment variables for sensitive configuration in production

## Future Enhancements

### Recommended Features to Add:
1. **Authentication**: Add Firebase Auth for admin login
2. **Role-based Access**: Different permissions for different admin roles
3. **Data Export**: Export data to CSV/Excel
4. **Advanced Filters**: More filtering options for all tables
5. **Bulk Operations**: Select and modify multiple records
6. **Notifications**: System notifications for important events
7. **Audit Log**: Track all admin actions
8. **Search**: Global search across all collections
9. **Reports**: Generate detailed reports
10. **Settings**: Admin panel configuration options

## Troubleshooting

### Firebase Connection Issues
- Verify Firebase configuration in `lib/firebase.ts`
- Check Firebase project settings
- Ensure Firestore is enabled in Firebase Console
- Verify network connectivity

### No Data Appearing
- Check if collections exist in Firestore
- Verify collection names match exactly
- Check browser console for errors
- Ensure Firebase Security Rules allow read access

### Build Errors
- Clear `.next` folder and rebuild
- Delete `node_modules` and reinstall
- Use `--legacy-peer-deps` flag with npm install

## Support

For issues or questions:
1. Check browser console for error messages
2. Verify Firebase configuration
3. Ensure all dependencies are installed
4. Check Firebase Firestore console for data

## License

Private project for PBMC application.
