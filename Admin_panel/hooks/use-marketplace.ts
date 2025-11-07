import { useEffect, useState } from 'react';
import { collection, onSnapshot, doc, getDoc } from 'firebase/firestore';
import { db } from '@/lib/firebase';

export interface Product {
  id: string;
  name: string;
  category: string;
  vendor: string;
  vendorId?: string;
  price: string;
  stock: number;
  sales: number;
  rating: number;
  status: 'Active' | 'Inactive';
  description?: string;
  imageUrl?: string;
}

export interface Order {
  id: string;
  orderId: string;
  customer: string;
  customerId: string;
  product: string;
  productId?: string;
  quantity: number;
  total: string;
  status: 'Pending' | 'Processing' | 'Shipped' | 'Delivered' | 'Cancelled';
  date: string;
}

export function useProducts() {
  const [products, setProducts] = useState<Product[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const productsRef = collection(db, 'products');

    // Set up real-time listener
    const unsubscribe = onSnapshot(
      productsRef,
      (snapshot) => {
        const productsData: Product[] = [];

        snapshot.forEach((doc) => {
          const data = doc.data();
          productsData.push({
            id: doc.id,
            name: data.name || 'Unknown Product',
            category: data.category || 'General',
            vendor: data.vendor || data.vendorName || 'Unknown Vendor',
            vendorId: data.vendorId,
            price: data.price || '$0.00',
            stock: data.stock || 0,
            sales: data.sales || 0,
            rating: data.rating || 0,
            status: data.status || 'Active',
            description: data.description,
            imageUrl: data.imageUrl,
          });
        });

        setProducts(productsData);
        setLoading(false);
      },
      (error) => {
        console.log('Products collection not found or error:', error);
        setProducts([]);
        setLoading(false);
      }
    );

    // Cleanup listener on unmount
    return () => unsubscribe();
  }, []);

  return { products, loading };
}

export function useOrders() {
  const [orders, setOrders] = useState<Order[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const ordersRef = collection(db, 'orders');

    // Set up real-time listener
    const unsubscribe = onSnapshot(
      ordersRef,
      async (snapshot) => {
        const ordersData: Order[] = [];

        for (const docSnap of snapshot.docs) {
          const data = docSnap.data();

          // Fetch customer name
          let customerName = 'Unknown';
          if (data.customerId) {
            try {
              const customerDoc = await getDoc(doc(db, 'users', data.customerId));
              if (customerDoc.exists()) {
                const customerData = customerDoc.data();
                customerName = customerData.name || customerData.displayName || 'Unknown';
              }
            } catch (err) {
              console.error('Error fetching customer:', err);
            }
          }

          ordersData.push({
            id: docSnap.id,
            orderId: data.orderId || docSnap.id,
            customer: customerName,
            customerId: data.customerId || '',
            product: data.productName || 'Unknown Product',
            productId: data.productId,
            quantity: data.quantity || 1,
            total: data.total || data.amount || '$0.00',
            status: data.status || 'Pending',
            date: data.createdAt?.toDate?.()?.toISOString().split('T')[0] || new Date().toISOString().split('T')[0],
          });
        }

        setOrders(ordersData);
        setLoading(false);
      },
      (error) => {
        console.log('Orders collection not found or error:', error);
        setOrders([]);
        setLoading(false);
      }
    );

    // Cleanup listener on unmount
    return () => unsubscribe();
  }, []);

  return { orders, loading };
}

export function useVendors() {
  const [vendors, setVendors] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Fetch vendors from users collection with role 'Vendor'
    const unsubscribe = onSnapshot(
      collection(db, 'users'),
      (snapshot) => {
        const vendorsData: any[] = [];
        snapshot.forEach((doc) => {
          const data = doc.data();
          if (data.role === 'Vendor') {
            vendorsData.push({
              id: doc.id,
              name: data.name || data.displayName || 'Unknown',
              email: data.email || '',
              status: data.status || 'Active',
              products: data.productsCount || 0,
              totalSales: data.totalSales || 0,
              rating: data.rating || 0,
            });
          }
        });
        setVendors(vendorsData);
        setLoading(false);
      },
      (err) => {
        console.error('Error fetching vendors:', err);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  return { vendors, loading };
}
