import { initializeApp, getApps } from 'firebase/app';
import { getFirestore, collection, onSnapshot, doc } from 'firebase/firestore';
import { getAuth } from 'firebase/auth';
import { getStorage } from 'firebase/storage';

const firebaseConfig = {
  apiKey: 'AIzaSyAJ4zkWfPDdaUztPD9x1AeedxRQTDsv9Do',
  appId: '1:144761383920:web:dbc9c7603e37d33f794b35',
  messagingSenderId: '144761383920',
  projectId: 'pbmc-fd391',
  authDomain: 'pbmc-fd391.firebaseapp.com',
  storageBucket: 'pbmc-fd391.firebasestorage.app',
  measurementId: 'G-LQ53GKVP0V',
};

// Initialize Firebase only if it hasn't been initialized yet
const app = getApps().length === 0 ? initializeApp(firebaseConfig) : getApps()[0];

// Initialize Firebase services
export const db = getFirestore(app);
export const auth = getAuth(app);
export const storage = getStorage(app);

// Function to handle connectivity status
export const handleConnectivity = () => {
  const connectedRef = doc(db, 'info', 'connected');
  return new Promise<boolean>((resolve) => {
    const unsubscribe = onSnapshot(connectedRef, (snap) => {
      if (snap.exists() && snap.data()?.connected === true) {
        resolve(true);
      } else {
        resolve(false);
      }
      unsubscribe();
    });
  });
};
export default app;
