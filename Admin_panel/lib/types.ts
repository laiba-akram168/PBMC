export interface Doctor {
  uid: string;
  name: string;
  email: string;
  phone: string;
  experience: string;
  specialty: 'Nutritionist' | 'Psychiatrist';
  certificateUrl: string;
  certificateFileName?: string;
  certificateFileSize?: number;
  role: 'doctor';
  isVerified: boolean;
  isApproved: boolean;
  approvalStatus: 'pending' | 'approved' | 'rejected';
  createdAt: any;
  updatedAt: any;
  rejectionReason?: string;
}

export interface User {
  uid: string;
  name: string;
  email: string;
  role: string;
  createdAt: any;
}

export interface Service {
  id: string;
  name: string;
  description: string;
  price: number;
  status: 'active' | 'inactive';
}

export interface Transaction {
  id: string;
  amount: number;
  type: 'income' | 'expense';
  date: any;
  description: string;
}

// Marketplace Types
export interface Product {
  id: string;
  name: string;
  description: string;
  category: string;
  categoryId?: string;
  vendor: string;
  vendorId?: string;
  price: number;
  compareAtPrice?: number; // Original price for discount display
  stock: number;
  lowStockThreshold: number; // Alert when stock falls below this
  sales: number;
  views: number;
  rating: number;
  reviewCount: number;
  status: 'active' | 'inactive' | 'out_of_stock' | 'discontinued';
  imageUrl?: string;
  images?: string[]; // Multiple product images
  tags?: string[]; // For search and filtering
  sku?: string; // Stock Keeping Unit
  weight?: number; // In grams
  dimensions?: {
    length: number;
    width: number;
    height: number;
  };
  createdAt: any;
  updatedAt: any;
  createdBy?: string;
}

export interface Category {
  id: string;
  name: string;
  description?: string;
  slug: string;
  icon?: string;
  imageUrl?: string;
  parentId?: string; // For subcategories
  productCount: number;
  status: 'active' | 'inactive';
  order: number; // Display order
  createdAt: any;
  updatedAt: any;
}

export interface Order {
  id: string;
  orderId: string; // Human-readable order ID (e.g., ORD-2024-001)
  customer: string;
  customerId: string;
  customerEmail: string;
  customerPhone?: string;
  products: OrderProduct[];
  subtotal: number;
  discount: number;
  tax: number;
  shippingCost: number;
  total: number;
  status: 'pending' | 'processing' | 'confirmed' | 'shipped' | 'delivered' | 'cancelled' | 'refunded';
  paymentStatus: 'pending' | 'completed' | 'failed' | 'refunded';
  paymentMethod?: string;
  shippingAddress: Address;
  billingAddress?: Address;
  trackingNumber?: string;
  notes?: string;
  adminNotes?: string;
  createdAt: any;
  updatedAt: any;
  deliveredAt?: any;
  cancelledAt?: any;
}

export interface OrderProduct {
  productId: string;
  productName: string;
  productImage?: string;
  quantity: number;
  price: number;
  total: number;
}

export interface Address {
  fullName: string;
  phone: string;
  addressLine1: string;
  addressLine2?: string;
  city: string;
  state: string;
  postalCode: string;
  country: string;
}

export interface Vendor {
  id: string;
  name: string;
  email: string;
  phone?: string;
  description?: string;
  logo?: string;
  rating: number;
  reviewCount: number;
  productsCount: number;
  totalSales: number;
  status: 'active' | 'inactive' | 'pending';
  address?: Address;
  bankDetails?: {
    accountName: string;
    accountNumber: string;
    bankName: string;
    routingNumber?: string;
  };
  createdAt: any;
  updatedAt: any;
}

export interface Review {
  id: string;
  productId: string;
  productName: string;
  customerId: string;
  customerName: string;
  rating: number;
  comment?: string;
  images?: string[];
  status: 'pending' | 'approved' | 'rejected';
  helpful: number;
  createdAt: any;
  updatedAt: any;
}
