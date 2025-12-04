/**
 * PBMC Marketplace - Product Seeding Script
 * Adds 500+ products across multiple categories
 * Run: node seed-products.js
 */

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./pbmc-fd391-firebase-adminsdk-fbsvc-91a6693a3f.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

// Product categories and their items
const productCategories = {
  'Postpartum Care': {
    subcategories: {
      'Recovery Essentials': [
        { name: 'Postpartum Recovery Kit', basePrice: 4500, description: 'Complete recovery essentials bundle' },
        { name: 'Perineal Ice Packs', basePrice: 800, description: 'Soothing cold therapy pads' },
        { name: 'Sitz Bath Basin', basePrice: 1200, description: 'Portable sitz bath for healing' },
        { name: 'Postpartum Pads', basePrice: 600, description: 'Extra absorbent maternity pads' },
        { name: 'Recovery Cream', basePrice: 950, description: 'Natural healing cream' },
        { name: 'C-Section Recovery Belt', basePrice: 2200, description: 'Abdominal support belt' },
        { name: 'Perineal Spray', basePrice: 750, description: 'Cooling relief spray' },
        { name: 'Postpartum Vitamins', basePrice: 1500, description: 'Essential nutrient supplement' },
        { name: 'Hemorrhoid Cream', basePrice: 850, description: 'Fast relief formula' },
        { name: 'Mesh Underwear Pack', basePrice: 450, description: 'Disposable postpartum underwear' },
      ],
      'Pain Relief': [
        { name: 'Hot Water Bottle', basePrice: 650, description: 'For cramp relief' },
        { name: 'Heating Pad', basePrice: 1800, description: 'Electric heating pad' },
        { name: 'Pain Relief Gel', basePrice: 900, description: 'Topical pain relief' },
        { name: 'Back Support Pillow', basePrice: 2500, description: 'Ergonomic lumbar support' },
        { name: 'Compression Socks', basePrice: 1200, description: 'Reduces swelling' },
        { name: 'Aromatherapy Kit', basePrice: 1600, description: 'Essential oils for relaxation' },
        { name: 'TENS Unit', basePrice: 3500, description: 'Electronic pain relief device' },
        { name: 'Magnesium Spray', basePrice: 1100, description: 'Muscle relaxation spray' },
      ],
    }
  },
  'Breastfeeding Supplies': {
    subcategories: {
      'Pumps & Accessories': [
        { name: 'Electric Breast Pump', basePrice: 8500, description: 'Double electric pump' },
        { name: 'Manual Breast Pump', basePrice: 2500, description: 'Portable hand pump' },
        { name: 'Breast Pump Bag', basePrice: 1800, description: 'Insulated carrying bag' },
        { name: 'Pumping Bra', basePrice: 1500, description: 'Hands-free pumping bra' },
        { name: 'Pump Parts Kit', basePrice: 1200, description: 'Replacement parts set' },
        { name: 'Battery Pack for Pump', basePrice: 2000, description: 'Portable power solution' },
        { name: 'Milk Storage Bottles', basePrice: 900, description: 'BPA-free bottles 6-pack' },
        { name: 'Pump Cleaning Wipes', basePrice: 450, description: 'Quick clean wipes' },
        { name: 'Silicone Pump Flange', basePrice: 1100, description: 'Comfortable fit flanges' },
        { name: 'Pump Carrying Case', basePrice: 1300, description: 'Hard shell protective case' },
      ],
      'Nursing Essentials': [
        { name: 'Nursing Pillow', basePrice: 2800, description: 'Ergonomic feeding pillow' },
        { name: 'Nursing Cover', basePrice: 1200, description: 'Privacy nursing cover' },
        { name: 'Nursing Pads (Disposable)', basePrice: 500, description: '60-pack disposable pads' },
        { name: 'Nursing Pads (Reusable)', basePrice: 900, description: '6-pack washable pads' },
        { name: 'Nipple Cream', basePrice: 850, description: 'Lanolin-based cream' },
        { name: 'Nursing Bra', basePrice: 1800, description: 'Comfortable support bra' },
        { name: 'Nursing Tank Top', basePrice: 1500, description: 'Built-in bra support' },
        { name: 'Breast Shells', basePrice: 700, description: 'Protects sore nipples' },
        { name: 'Nursing Nightgown', basePrice: 2200, description: 'Easy access sleepwear' },
        { name: 'Nipple Shield', basePrice: 600, description: 'Helps with latching' },
      ],
      'Milk Storage': [
        { name: 'Milk Storage Bags', basePrice: 800, description: '50-pack freezer bags' },
        { name: 'Milk Storage Organizer', basePrice: 1500, description: 'Freezer organization system' },
        { name: 'Bottle Warmer', basePrice: 2500, description: 'Fast bottle warmer' },
        { name: 'Milk Storage Labels', basePrice: 300, description: 'Date tracking labels' },
        { name: 'Cooler Bag', basePrice: 1600, description: 'Insulated milk cooler' },
        { name: 'Ice Packs for Milk', basePrice: 450, description: 'Reusable ice packs' },
      ],
    }
  },
  'Baby Care Products': {
    subcategories: {
      'Diapers & Changing': [
        { name: 'Newborn Diapers', basePrice: 1200, description: 'Size N, 40-pack' },
        { name: 'Size 1 Diapers', basePrice: 1300, description: '8-14 lbs, 44-pack' },
        { name: 'Size 2 Diapers', basePrice: 1400, description: '12-18 lbs, 40-pack' },
        { name: 'Size 3 Diapers', basePrice: 1500, description: '16-28 lbs, 36-pack' },
        { name: 'Diaper Cream', basePrice: 650, description: 'Prevents diaper rash' },
        { name: 'Changing Pad', basePrice: 1800, description: 'Portable changing pad' },
        { name: 'Diaper Bag', basePrice: 3500, description: 'Multi-compartment bag' },
        { name: 'Diaper Pail', basePrice: 2800, description: 'Odor-locking pail' },
        { name: 'Wet Wipes', basePrice: 500, description: 'Gentle baby wipes, 80-pack' },
        { name: 'Changing Table', basePrice: 8500, description: 'Wooden changing station' },
      ],
      'Bath & Skin Care': [
        { name: 'Baby Bath Tub', basePrice: 2200, description: 'Infant to toddler tub' },
        { name: 'Baby Shampoo', basePrice: 600, description: 'Tear-free formula' },
        { name: 'Baby Body Wash', basePrice: 650, description: 'Gentle cleanser' },
        { name: 'Baby Lotion', basePrice: 700, description: 'Moisturizing lotion' },
        { name: 'Baby Oil', basePrice: 550, description: 'Mineral oil blend' },
        { name: 'Baby Powder', basePrice: 450, description: 'Talc-free powder' },
        { name: 'Bath Thermometer', basePrice: 400, description: 'Digital thermometer' },
        { name: 'Hooded Towel', basePrice: 900, description: 'Soft hooded towel' },
        { name: 'Washcloths Set', basePrice: 600, description: '6-pack washcloths' },
        { name: 'Bath Toys Set', basePrice: 800, description: 'Floating toys 5-pack' },
      ],
      'Health & Safety': [
        { name: 'Digital Thermometer', basePrice: 1200, description: 'Quick-read thermometer' },
        { name: 'Nasal Aspirator', basePrice: 650, description: 'Electric nasal aspirator' },
        { name: 'Baby Nail Clipper', basePrice: 400, description: 'Safe nail clipper' },
        { name: 'Medicine Dropper', basePrice: 300, description: 'Oral medicine dispenser' },
        { name: 'First Aid Kit', basePrice: 1800, description: 'Baby first aid essentials' },
        { name: 'Humidifier', basePrice: 3500, description: 'Cool mist humidifier' },
        { name: 'Baby Monitor', basePrice: 5500, description: 'Video baby monitor' },
        { name: 'Night Light', basePrice: 800, description: 'Soft glow night light' },
      ],
    }
  },
  'Maternity Clothing': {
    subcategories: {
      'Tops & Dresses': [
        { name: 'Maternity T-Shirt', basePrice: 1200, description: 'Comfortable cotton tee' },
        { name: 'Nursing Dress', basePrice: 2500, description: 'Easy access dress' },
        { name: 'Maternity Tunic', basePrice: 1800, description: 'Flowy tunic top' },
        { name: 'Maternity Blouse', basePrice: 2200, description: 'Professional blouse' },
        { name: 'Long Sleeve Maternity Top', basePrice: 1600, description: 'Stretchy long sleeve' },
        { name: 'Maternity Tank Top', basePrice: 900, description: 'Basic tank top' },
        { name: 'Maternity Sweater', basePrice: 2800, description: 'Cozy sweater' },
        { name: 'Maternity Maxi Dress', basePrice: 3200, description: 'Full-length dress' },
      ],
      'Bottoms': [
        { name: 'Maternity Leggings', basePrice: 1500, description: 'Stretchy leggings' },
        { name: 'Maternity Jeans', basePrice: 3500, description: 'Denim with belly panel' },
        { name: 'Maternity Pants', basePrice: 2800, description: 'Professional pants' },
        { name: 'Maternity Shorts', basePrice: 1800, description: 'Summer shorts' },
        { name: 'Maternity Yoga Pants', basePrice: 2200, description: 'Workout pants' },
      ],
      'Undergarments': [
        { name: 'Maternity Underwear', basePrice: 1200, description: '3-pack underwear' },
        { name: 'Maternity Bra', basePrice: 2000, description: 'Supportive bra' },
        { name: 'Sports Bra', basePrice: 1800, description: 'Maternity sports bra' },
        { name: 'Belly Band', basePrice: 1000, description: 'Supportive belly band' },
      ],
    }
  },
  'Feeding Accessories': {
    subcategories: {
      'Bottles & Nipples': [
        { name: 'Glass Baby Bottles', basePrice: 1800, description: '4-pack glass bottles' },
        { name: 'Plastic Baby Bottles', basePrice: 1200, description: '6-pack BPA-free bottles' },
        { name: 'Anti-Colic Bottles', basePrice: 2200, description: 'Reduces gas bottles' },
        { name: 'Bottle Nipples', basePrice: 600, description: 'Slow flow nipples 4-pack' },
        { name: 'Bottle Brush', basePrice: 450, description: 'Cleaning brush set' },
        { name: 'Drying Rack', basePrice: 1200, description: 'Bottle drying rack' },
        { name: 'Bottle Sterilizer', basePrice: 3500, description: 'Electric sterilizer' },
      ],
      'Formula & Prep': [
        { name: 'Formula Dispenser', basePrice: 800, description: 'Portable dispenser' },
        { name: 'Water Pitcher', basePrice: 1000, description: 'Filtered water pitcher' },
        { name: 'Bottle Insulator', basePrice: 600, description: 'Keeps bottles warm' },
        { name: 'Formula Storage', basePrice: 900, description: 'Airtight container' },
      ],
      'Solid Food': [
        { name: 'High Chair', basePrice: 8500, description: 'Adjustable high chair' },
        { name: 'Baby Food Maker', basePrice: 4500, description: 'Steam & blend system' },
        { name: 'Baby Spoons', basePrice: 500, description: 'Soft tip spoons 6-pack' },
        { name: 'Baby Bowls', basePrice: 700, description: 'Suction bowls 3-pack' },
        { name: 'Sippy Cups', basePrice: 1200, description: 'Spill-proof cups 2-pack' },
        { name: 'Baby Food Storage', basePrice: 900, description: 'Freezer trays' },
        { name: 'Bibs Set', basePrice: 800, description: 'Waterproof bibs 5-pack' },
        { name: 'Snack Container', basePrice: 600, description: 'Portable snack cup' },
      ],
    }
  },
  'Baby Furniture': {
    subcategories: {
      'Nursery Essentials': [
        { name: 'Baby Crib', basePrice: 25000, description: 'Convertible crib' },
        { name: 'Crib Mattress', basePrice: 8500, description: 'Firm support mattress' },
        { name: 'Crib Sheets', basePrice: 1500, description: 'Fitted sheets 2-pack' },
        { name: 'Bassinet', basePrice: 12000, description: 'Bedside bassinet' },
        { name: 'Rocking Chair', basePrice: 18000, description: 'Nursery glider' },
        { name: 'Dresser', basePrice: 22000, description: '6-drawer dresser' },
        { name: 'Bookshelf', basePrice: 8500, description: 'Kids bookshelf' },
        { name: 'Storage Bins', basePrice: 2500, description: 'Fabric bins 3-pack' },
      ],
      'Bedding & Decor': [
        { name: 'Crib Bumper', basePrice: 2200, description: 'Breathable bumper' },
        { name: 'Baby Blanket', basePrice: 1800, description: 'Soft fleece blanket' },
        { name: 'Swaddle Blankets', basePrice: 1500, description: 'Muslin swaddles 3-pack' },
        { name: 'Mobile', basePrice: 2500, description: 'Musical crib mobile' },
        { name: 'Wall Decals', basePrice: 1200, description: 'Nursery wall stickers' },
        { name: 'Nursery Lamp', basePrice: 2800, description: 'Table lamp' },
        { name: 'Curtains', basePrice: 3500, description: 'Blackout curtains' },
      ],
    }
  },
  'Baby Gear': {
    subcategories: {
      'Strollers & Carriers': [
        { name: 'Full-Size Stroller', basePrice: 15000, description: 'All-terrain stroller' },
        { name: 'Lightweight Stroller', basePrice: 8500, description: 'Compact stroller' },
        { name: 'Double Stroller', basePrice: 22000, description: 'Twin stroller' },
        { name: 'Baby Carrier', basePrice: 5500, description: 'Ergonomic carrier' },
        { name: 'Baby Wrap', basePrice: 3500, description: 'Stretchy wrap carrier' },
        { name: 'Stroller Organizer', basePrice: 1500, description: 'Parent organizer' },
        { name: 'Rain Cover', basePrice: 1200, description: 'Universal rain cover' },
        { name: 'Stroller Fan', basePrice: 1000, description: 'Clip-on fan' },
      ],
      'Car Seats': [
        { name: 'Infant Car Seat', basePrice: 12000, description: 'Rear-facing car seat' },
        { name: 'Convertible Car Seat', basePrice: 18000, description: 'Grows with baby' },
        { name: 'Booster Seat', basePrice: 6500, description: 'High back booster' },
        { name: 'Car Seat Cover', basePrice: 2200, description: 'Weather protection' },
        { name: 'Car Seat Mirror', basePrice: 1200, description: 'Rear-facing mirror' },
      ],
      'Travel Accessories': [
        { name: 'Diaper Backpack', basePrice: 4500, description: 'Travel diaper bag' },
        { name: 'Portable Crib', basePrice: 8500, description: 'Travel play yard' },
        { name: 'Travel High Chair', basePrice: 3500, description: 'Portable seat' },
        { name: 'Baby Travel Bed', basePrice: 5500, description: 'Pop-up travel bed' },
      ],
    }
  },
  'Toys & Entertainment': {
    subcategories: {
      'Newborn Toys': [
        { name: 'Rattle Set', basePrice: 800, description: 'Baby rattles 4-pack' },
        { name: 'Teething Toys', basePrice: 600, description: 'Teether set 3-pack' },
        { name: 'Soft Blocks', basePrice: 1200, description: 'Fabric blocks 6-pack' },
        { name: 'Activity Gym', basePrice: 4500, description: 'Play mat with toys' },
        { name: 'Pacifier', basePrice: 400, description: 'Orthodontic pacifier 2-pack' },
        { name: 'Pacifier Clip', basePrice: 300, description: 'Pacifier holder' },
      ],
      'Development Toys': [
        { name: 'Shape Sorter', basePrice: 1500, description: 'Learning toy' },
        { name: 'Stacking Rings', basePrice: 1200, description: 'Rainbow stacker' },
        { name: 'Board Books', basePrice: 800, description: 'Baby books 3-pack' },
        { name: 'Musical Toy', basePrice: 2200, description: 'Interactive music toy' },
        { name: 'Push Toy', basePrice: 3500, description: 'Walker toy' },
      ],
      'Comfort Items': [
        { name: 'Stuffed Animal', basePrice: 1200, description: 'Soft plush toy' },
        { name: 'Lovey Blanket', basePrice: 900, description: 'Security blanket' },
        { name: 'Sound Machine', basePrice: 2800, description: 'White noise machine' },
        { name: 'Star Projector', basePrice: 3500, description: 'Night sky projector' },
      ],
    }
  },
  'Health & Wellness': {
    subcategories: {
      'Mom\'s Health': [
        { name: 'Prenatal Vitamins', basePrice: 1800, description: 'Daily supplements' },
        { name: 'Postnatal Vitamins', basePrice: 1800, description: 'Recovery vitamins' },
        { name: 'Iron Supplements', basePrice: 1200, description: 'Iron pills' },
        { name: 'Calcium Tablets', basePrice: 1000, description: 'Bone health' },
        { name: 'Omega-3 Supplements', basePrice: 1500, description: 'DHA for mom & baby' },
        { name: 'Protein Powder', basePrice: 3500, description: 'Lactation protein' },
        { name: 'Herbal Tea', basePrice: 800, description: 'Lactation tea' },
        { name: 'Energy Bars', basePrice: 1200, description: 'Nursing snack bars' },
      ],
      'Baby Health': [
        { name: 'Infant Vitamins', basePrice: 1200, description: 'Vitamin D drops' },
        { name: 'Probiotic Drops', basePrice: 1500, description: 'Digestive health' },
        { name: 'Gripe Water', basePrice: 650, description: 'Gas relief' },
        { name: 'Saline Drops', basePrice: 400, description: 'Nasal drops' },
        { name: 'Baby Sunscreen', basePrice: 900, description: 'SPF 50 lotion' },
      ],
      'Fitness & Recovery': [
        { name: 'Yoga Mat', basePrice: 2500, description: 'Exercise mat' },
        { name: 'Resistance Bands', basePrice: 1500, description: 'Workout bands set' },
        { name: 'Exercise Ball', basePrice: 2200, description: 'Stability ball' },
        { name: 'Kegel Exerciser', basePrice: 1800, description: 'Pelvic floor trainer' },
        { name: 'Belly Wrap', basePrice: 2500, description: 'Postpartum wrap' },
      ],
    }
  },
  'Books & Education': {
    subcategories: {
      'Parenting Books': [
        { name: 'Baby Sleep Guide', basePrice: 1500, description: 'Sleep training book' },
        { name: 'Breastfeeding Guide', basePrice: 1400, description: 'Nursing manual' },
        { name: 'First Year Guide', basePrice: 1600, description: 'Monthly milestones' },
        { name: 'Postpartum Recovery', basePrice: 1300, description: 'Recovery guide' },
        { name: 'Baby Food Cookbook', basePrice: 1800, description: 'Recipes for babies' },
      ],
      'Baby Books': [
        { name: 'Touch & Feel Books', basePrice: 900, description: 'Sensory books 3-pack' },
        { name: 'Nursery Rhymes', basePrice: 800, description: 'Classic rhymes book' },
        { name: 'Baby\'s First Words', basePrice: 700, description: 'Learning book' },
        { name: 'Bedtime Stories', basePrice: 1000, description: 'Story collection' },
      ],
    }
  },
};

// Generate variations for each product
function generateProductVariations(baseProduct, category, subcategory) {
  const variations = [];
  const colors = ['White', 'Pink', 'Blue', 'Gray', 'Beige', 'Mint', 'Lavender', 'Yellow', 'Coral', 'Sage'];
  const sizes = ['Small', 'Medium', 'Large', 'XL', 'One Size'];
  const brands = ['BabyBliss', 'MamaCare', 'TinyTot', 'NestNurture', 'PureParent', 'LittleLove', 'CozyBaby', 'MomEase'];
  
  // Determine number of variations based on product type
  let numVariations;
  if (baseProduct.basePrice > 10000) {
    numVariations = 2; // Expensive items get fewer variations
  } else if (baseProduct.basePrice > 5000) {
    numVariations = 3;
  } else {
    numVariations = 4;
  }
  
  for (let i = 0; i < numVariations; i++) {
    const color = colors[Math.floor(Math.random() * colors.length)];
    const size = sizes[Math.floor(Math.random() * sizes.length)];
    const brand = brands[Math.floor(Math.random() * brands.length)];
    
    // Price variation
    const priceVariation = baseProduct.basePrice * (0.9 + Math.random() * 0.3); // ±20%
    const price = Math.round(priceVariation / 50) * 50; // Round to nearest 50
    
    // Stock variation
    const stock = Math.floor(Math.random() * 200) + 20; // 20-220 units
    
    // Determine if product should have color/size in name
    const hasColor = !['vitamins', 'supplements', 'cream', 'oil', 'powder', 'guide', 'book'].some(word => 
      baseProduct.name.toLowerCase().includes(word)
    );
    
    const hasSize = ['clothing', 'bra', 'underwear', 'shirt', 'dress', 'pants', 'leggings', 'jeans'].some(word =>
      baseProduct.name.toLowerCase().includes(word) || category === 'Maternity Clothing'
    );
    
    let productName = `${brand} ${baseProduct.name}`;
    if (hasColor) productName += ` - ${color}`;
    if (hasSize) productName += ` (${size})`;
    
    variations.push({
      name: productName,
      description: baseProduct.description,
      price: price,
      category: category,
      subcategory: subcategory,
      stock: stock,
      brand: brand,
      color: hasColor ? color : null,
      size: hasSize ? size : null,
      images: [`https://via.placeholder.com/400x400/cccccc/666666?text=${encodeURIComponent(baseProduct.name)}`],
      featured: Math.random() > 0.9, // 10% chance of being featured
      rating: Number((4.0 + Math.random() * 1.0).toFixed(1)), // 4.0-5.0 rating
      reviewCount: Math.floor(Math.random() * 100),
      status: 'active', // Required for Flutter app
      sales: Math.floor(Math.random() * 50), // Random sales count
      lowStockThreshold: 10,
      tags: [category.toLowerCase(), subcategory.toLowerCase(), brand.toLowerCase()],
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
  
  return variations;
}

// Generate all products
async function seedProducts() {
  console.log('🌱 Starting product seeding...\n');
  
  let totalProducts = 0;
  let batch = db.batch();
  let batchCount = 0;
  const MAX_BATCH_SIZE = 500;
  
  for (const [category, categoryData] of Object.entries(productCategories)) {
    console.log(`📦 Category: ${category}`);
    
    for (const [subcategory, products] of Object.entries(categoryData.subcategories)) {
      console.log(`  📂 Subcategory: ${subcategory}`);
      
      for (const baseProduct of products) {
        const variations = generateProductVariations(baseProduct, category, subcategory);
        
        for (const product of variations) {
          const productRef = db.collection('Products').doc();
          batch.set(productRef, product);
          batchCount++;
          totalProducts++;
          
          // Commit batch if it reaches max size
          if (batchCount >= MAX_BATCH_SIZE) {
            await batch.commit();
            console.log(`    ✅ Committed batch of ${batchCount} products`);
            batch = db.batch(); // Create new batch
            batchCount = 0;
          }
        }
      }
    }
  }
  
  // Commit remaining products
  if (batchCount > 0) {
    await batch.commit();
    console.log(`    ✅ Committed final batch of ${batchCount} products`);
  }
  
  console.log(`\n🎉 Successfully added ${totalProducts} products!`);
  console.log(`\n📊 Breakdown by category:`);
  
  // Get counts by category
  for (const category of Object.keys(productCategories)) {
    const snapshot = await db.collection('Products').where('category', '==', category).get();
    console.log(`   ${category}: ${snapshot.size} products`);
  }
}

// Create categories collection
async function seedCategories() {
  console.log('\n📁 Creating categories...');
  
  const categoriesData = Object.keys(productCategories).map((name, index) => ({
    name,
    description: `Quality ${name.toLowerCase()} products`,
    icon: '🏪',
    status: 'active', // Required for Flutter app
    order: index,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  }));
  
  const batch = db.batch();
  categoriesData.forEach(category => {
    const ref = db.collection('Categories').doc();
    batch.set(ref, category);
  });
  
  await batch.commit();
  console.log(`✅ Created ${categoriesData.length} categories`);
}

// Main execution
async function main() {
  try {
    console.log('🚀 PBMC Marketplace Product Seeder\n');
    console.log('This will add 500+ products to your Firestore database\n');
    
    await seedCategories();
    await seedProducts();
    
    console.log('\n✨ Seeding complete!');
    console.log('\nNext steps:');
    console.log('1. Check your Firebase Console: https://console.firebase.google.com');
    console.log('2. View products in Admin Panel: http://localhost:3000/products');
    console.log('3. Products are now available in the Flutter marketplace app\n');
    
    process.exit(0);
  } catch (error) {
    console.error('❌ Error seeding products:', error);
    process.exit(1);
  }
}

main();
