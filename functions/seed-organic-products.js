/**
 * PBMC Marketplace - Organic Postpartum Healing Products Seeding Script
 * 50 curated products focused on vitamins, supplements, and organic healing items
 * Run: node seed-organic-products.js
 */

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./pbmc-fd391-firebase-adminsdk-fbsvc-91a6693a3f.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

// Helper function to generate random price between PKR 2000-3000 (in cents: 200000-300000)
const randomPrice = () => Math.floor(Math.random() * (300000 - 200000 + 1)) + 200000;

// Organic Postpartum Healing Products - 50 Curated Products
const organicProducts = [
  // === VITAMINS & SUPPLEMENTS (15 products) ===
  {
    name: 'Postnatal Multivitamin Complex',
    description: 'Complete organic multivitamin specifically formulated for postpartum mothers. Contains essential vitamins A, B-complex, C, D3, E, and K2, plus iron, calcium, and folate. Supports energy levels, immune function, and breastfeeding nutrition. Third-party tested, non-GMO, and gentle on stomach.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse2.mm.bing.net/th/id/OIP.q635JV91G-eGOkTkdvpoXgHaHF?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 50,
    vendor: 'PBMC Organics',
    isOrganic: true,
    isFeatured: true,
    tags: ['vitamins', 'postnatal', 'multivitamin', 'energy', 'immune'],
    rating: 4.8,
    reviewCount: 127,
    discount: 15.0,
  },
  {
    name: 'Vitamin D3 + K2 Drops',
    description: 'Organic liquid vitamin D3 (5000 IU) combined with vitamin K2 for optimal calcium absorption and bone health. Essential for postpartum recovery, mood support, and calcium metabolism. MCT oil base for better absorption. Perfect for breastfeeding mothers.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://m.media-amazon.com/images/I/71f6xL+oDBL._AC_SL1500_.jpg'],
    stock: 75,
    vendor: 'Nature\'s Healing',
    isOrganic: true,
    tags: ['vitamin-d', 'bone-health', 'mood', 'calcium'],
    rating: 4.7,
    reviewCount: 89,
  },
  {
    name: 'Iron + Vitamin C Complex',
    description: 'Gentle iron supplement with vitamin C for maximum absorption. Helps rebuild iron stores depleted during pregnancy and childbirth. Includes organic beetroot and spinach extracts. Non-constipating formula with delayed-release capsules.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse1.mm.bing.net/th/id/OIP.kTTKbbOfd7msAJ0dX3wpvgHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 60,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['iron', 'anemia', 'energy', 'blood-health'],
    rating: 4.6,
    reviewCount: 103,
    discount: 10.0,
  },
  {
    name: 'Omega-3 DHA Fish Oil',
    description: 'Premium wild-caught fish oil with high DHA concentration for brain health and postpartum mood support. Supports baby\'s brain development through breast milk. Molecularly distilled, mercury-free, and lemon-flavored to eliminate fishy aftertaste.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse1.mm.bing.net/th/id/OIP.Rhu1_MpFpl_rlw4-gqNWeAHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 45,
    vendor: 'Ocean Pure',
    isOrganic: true,
    isFeatured: true,
    tags: ['omega-3', 'dha', 'brain-health', 'mood'],
    rating: 4.9,
    reviewCount: 156,
  },
  {
    name: 'B-Complex + Folate',
    description: 'Organic B-vitamin complex with methylfolate (active B9) for energy, mood, and nervous system support. Helps combat postpartum fatigue and supports breastfeeding nutrition. Contains all 8 B vitamins in bioavailable forms.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://i5.walmartimages.com/seo/1-Body-Vitamin-B-Complex-Supplement-5-MTHF-Folate-with-B1-B2-B5-B6-Methyl-B12-Niacin-Biotin_561a6f8e-9e68-4371-a819-0a66f56c347a.2cd8ce7c1ebb22f6c362374aad19a5af.png?odnHeight=580&odnWidth=580&odnBg=FFFFFF'],
    stock: 55,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['b-vitamins', 'energy', 'mood', 'folate'],
    rating: 4.5,
    reviewCount: 78,
  },
  {
    name: 'Calcium + Magnesium Citrate',
    description: 'Highly absorbable calcium and magnesium in citrate form for bone health, muscle recovery, and sleep support. Essential minerals often depleted during pregnancy and breastfeeding. 2:1 calcium to magnesium ratio for optimal balance.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://m.media-amazon.com/images/I/819JqZ1BXWL._AC_SL1500_.jpg'],
    stock: 70,
    vendor: 'Nature\'s Healing',
    isOrganic: true,
    tags: ['calcium', 'magnesium', 'bone-health', 'sleep'],
    rating: 4.7,
    reviewCount: 92,
  },
  {
    name: 'Vitamin C Immune Boost',
    description: 'Organic vitamin C from acerola cherry and camu camu berry. Supports immune function, collagen production, and iron absorption. Gentle on stomach with added bioflavonoids for enhanced absorption. 1000mg per serving.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse3.mm.bing.net/th/id/OIP.7vba9PYxHJIz7NAyFGJVrwHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 80,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['vitamin-c', 'immune', 'antioxidant'],
    rating: 4.6,
    reviewCount: 67,
    discount: 12.0,
  },
  {
    name: 'Zinc + Selenium Complex',
    description: 'Essential minerals for immune function, wound healing, and thyroid health. Supports postpartum recovery and skin healing from C-section or perineal tears. Includes copper to prevent zinc-copper imbalance.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tetra-lab.ru/wp-content/uploads/2022/04/tetralab_selenium_zinc_complex_90t.jpg'],
    stock: 65,
    vendor: 'Nature\'s Healing',
    isOrganic: true,
    tags: ['zinc', 'selenium', 'immune', 'healing'],
    rating: 4.4,
    reviewCount: 54,
  },
  {
    name: 'Probiotic + Prebiotic Blend',
    description: '50 billion CFU multi-strain probiotic with organic prebiotic fiber. Supports digestive health, immune function, and mood balance through the gut-brain axis. Shelf-stable and dairy-free. Essential for postpartum gut health.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse4.mm.bing.net/th/id/OIP.3zE85rxHOrdpjSFwFhDbRwHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 40,
    vendor: 'Gut Health Pro',
    isOrganic: true,
    isFeatured: true,
    tags: ['probiotic', 'digestive', 'immune', 'gut-health'],
    rating: 4.8,
    reviewCount: 134,
  },
  {
    name: 'Collagen Peptides Powder',
    description: 'Grass-fed bovine collagen peptides for skin elasticity, hair strength, and joint health. Helps repair stretched skin and strengthen pelvic floor. Unflavored, easily dissolved in any beverage. Type I and III collagen.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse4.mm.bing.net/th/id/OIP.hzBnib5a5hAmtES_ZVVmxgHaKV?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 35,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['collagen', 'skin', 'joints', 'hair'],
    rating: 4.7,
    reviewCount: 98,
    discount: 20.0,
  },
  {
    name: 'Turmeric Curcumin Complex',
    description: 'Organic turmeric with black pepper extract (BioPerine) for enhanced absorption. Powerful anti-inflammatory for postpartum recovery, joint pain, and mood support. 1500mg curcuminoids per serving with 95% standardization.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse4.mm.bing.net/th/id/OIP.65-dlRpFF6tq6JT_gN8MSAHaOq?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 50,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['turmeric', 'anti-inflammatory', 'pain-relief', 'mood'],
    rating: 4.6,
    reviewCount: 87,
  },
  {
    name: 'Evening Primrose Oil',
    description: 'Organic cold-pressed evening primrose oil rich in gamma-linolenic acid (GLA). Supports hormonal balance, breast health, and skin healing. Helps with postpartum mood swings and promotes healthy milk production.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse4.mm.bing.net/th/id/OIP.ob7lh1P59H12lKpseYpqMwHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 45,
    vendor: 'Nature\'s Healing',
    isOrganic: true,
    tags: ['hormones', 'breastfeeding', 'skin', 'gla'],
    rating: 4.5,
    reviewCount: 71,
  },
  {
    name: 'Ashwagandha Root Extract',
    description: 'Organic ashwagandha (KSM-66) for stress relief, energy, and hormonal balance. Adaptogenic herb that helps the body cope with postpartum stress. Supports thyroid function and reduces cortisol levels. 600mg per capsule.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse4.mm.bing.net/th/id/OIP.FXlKtXuuG_fsGc8gNGznnQHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 55,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    isFeatured: true,
    tags: ['adaptogen', 'stress', 'energy', 'hormones'],
    rating: 4.7,
    reviewCount: 112,
  },
  {
    name: 'Vitamin E + Mixed Tocopherols',
    description: 'Natural vitamin E complex from sunflower oil with mixed tocopherols and tocotrienols. Powerful antioxidant for skin healing, scar reduction, and immune support. Supports perineal and C-section healing.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://i5.walmartimages.com/asr/4121a982-056e-41fb-8b26-02511b8533b5.01cbd14e127e865b41219e2c93eb384b.png?odnWidth=612&odnHeight=612&odnBg=ffffff'],
    stock: 60,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['vitamin-e', 'antioxidant', 'skin', 'healing'],
    rating: 4.5,
    reviewCount: 63,
  },
  {
    name: 'Herbal Sleep Support',
    description: 'Organic herbal blend with valerian root, passionflower, chamomile, and magnesium. Promotes restful sleep between baby feedings. Non-habit forming and safe for breastfeeding mothers. Helps with postpartum insomnia.',
    price: randomPrice(),
    category: 'Vitamins & Supplements',
    images: ['https://tse1.mm.bing.net/th/id/OIP.G4PLqdwhLe4vdwvHDtq9oAHaJ4?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 42,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['sleep', 'relaxation', 'herbs', 'magnesium'],
    rating: 4.6,
    reviewCount: 85,
  },

  // === LACTATION SUPPORT (10 products) ===
  {
    name: 'Organic Lactation Tea Blend',
    description: 'Premium herbal tea with fenugreek, blessed thistle, fennel, and raspberry leaf. Naturally supports healthy milk production. Delicious vanilla-spice flavor. Caffeine-free. 30 biodegradable tea bags per box.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://themotherhoododyssey.com.au/cdn/shop/files/D943301B-243C-46F2-BAE1-C0A2FE0EDD67.jpg?v=1711319461&width=1946'],
    stock: 100,
    vendor: 'Mother\'s Milk Co',
    isOrganic: true,
    isFeatured: true,
    tags: ['lactation', 'tea', 'fenugreek', 'milk-supply'],
    rating: 4.8,
    reviewCount: 245,
    discount: 10.0,
  },
  {
    name: 'Lactation Support Capsules',
    description: 'Comprehensive herbal lactation supplement with fenugreek, blessed thistle, fennel, and goat\'s rue. Clinically studied ingredients to support milk production. Vegan capsules, gluten-free. 60 capsules per bottle.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://www.bing.com/images/search?view=detailV2&ccid=z32%2f5lP6&id=E6890D1459107858F4EB1A8DCD54D91E80E33B11&thid=OIP.z32_5lP6gV664Sw6dT2NwQHaG6&mediaurl=https%3a%2f%2fi5.walmartimages.com%2fseo%2fPure-Mom-Organic-Lactation-Support-60-Vegan-Capsules-Pure-Co_9d1b7b98-0d1e-4da2-82d9-d363b71aaa82.8fe03b7a680348e9fc60b4b663683db9.jpeg&cdnurl=https%3a%2f%2fth.bing.com%2fth%2fid%2fR.cf7dbfe653fa815ebae12c3a753d8dc1%3frik%3dETvjgB7ZVM2NGg%26pid%3dImgRaw%26r%3d0&exph=1600&expw=1715&q=Lactation+Support+Capsules&FORM=IRPRST&ck=4AEA0CDEC69A9D048BF5B85F10AC1627&selectedIndex=0&itb=0'],
    stock: 85,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['lactation', 'fenugreek', 'herbs', 'capsules'],
    rating: 4.7,
    reviewCount: 178,
  },
  {
    name: 'Moringa Leaf Powder',
    description: 'Pure organic moringa leaf powder, rich in vitamins, minerals, and antioxidants. Naturally supports milk production and provides essential nutrients. Mix into smoothies, oatmeal, or beverages. 227g powder.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://tse1.mm.bing.net/th/id/OIP.O9rvNGhQqTS37oxnHzGK6gHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 70,
    vendor: 'Green Earth',
    isOrganic: true,
    tags: ['moringa', 'superfood', 'lactation', 'powder'],
    rating: 4.6,
    reviewCount: 92,
  },
  {
    name: 'Brewer\'s Yeast Lactation Supplement',
    description: 'High-quality nutritional brewer\'s yeast fortified with B-vitamins and chromium. Supports energy and healthy milk supply. Great for lactation cookies and smoothies. Gluten-free, non-GMO. 400g powder.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://i5.walmartimages.com/seo/Brewers-Yeast-Powder-for-Lactation-Brewer-s-Yeast-for-Breastfeeding-Mothers-Mild-Nutty-Flavored-Unsweetened-and-Debittered-2-lb_6519c9da-1467-4db7-8497-ef5e8c3a45c2.fbde6e12a4fe6fe6a91e57759ffba8bd.jpeg'],
    stock: 65,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['brewers-yeast', 'b-vitamins', 'lactation', 'energy'],
    rating: 4.5,
    reviewCount: 87,
  },
  {
    name: 'Organic Lactation Cookie Mix',
    description: 'Delicious oatmeal chocolate chip lactation cookie mix with brewers yeast, flaxseed, and fenugreek. Just add butter and eggs. Makes 24 cookies. Supports milk supply while satisfying sweet cravings.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://tse2.mm.bing.net/th/id/OIP.-aTX_T6kovHaoGw2aguz4QAAAA?cb=ucfimg2&ucfimg=1&w=450&h=450&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 55,
    vendor: 'Mother\'s Milk Co',
    isOrganic: true,
    isFeatured: true,
    tags: ['lactation-cookies', 'snacks', 'oats', 'fenugreek'],
    rating: 4.9,
    reviewCount: 312,
    discount: 15.0,
  },
  {
    name: 'Fennel Seed Tea',
    description: 'Organic whole fennel seeds for brewing lactation tea. Traditional galactagogue used for centuries. Helps with digestion and may reduce colic in baby. Sweet licorice-like flavor. 113g per package.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://th.bing.com/th/id/R.ef125501318c6469d3aed6735d6dd498?rik=ivZgT7t5ptXVmA&riu=http%3a%2f%2fwww.crystalrockproducts.com%2fcdn%2fshop%2ffiles%2fFennelSeedTea_1_1024x1024.jpg%3fv%3d1686753316&ehk=5p2e8lg54LWguBpOpHFfpYTWjCkb4HVV3HBYxHuXbxc%3d&risl=&pid=ImgRaw&r=0'],
    stock: 90,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['fennel', 'tea', 'digestion', 'lactation'],
    rating: 4.4,
    reviewCount: 76,
  },
  {
    name: 'Lactation Protein Powder',
    description: 'Organic plant-based protein powder with added lactation herbs. Vanilla flavor with fenugreek, blessed thistle, and fennel. 20g protein per serving. Perfect for smoothies. 454g container.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://m.media-amazon.com/images/I/61DHHifYu8L._SL1200_.jpg'],
    stock: 45,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['protein', 'lactation', 'smoothie', 'plant-based'],
    rating: 4.7,
    reviewCount: 143,
  },
  {
    name: 'Herbal Milk Flow Tincture',
    description: 'Liquid herbal extract with fenugreek, goat\'s rue, and fennel. Fast-absorbing tincture for lactation support. Alcohol-free glycerin base. Take directly or add to beverages. 60ml bottle with dropper.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://tse4.mm.bing.net/th/id/OIP.3uur4nEFwJYEvI5j8hShUgHaJ4?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 50,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['tincture', 'herbs', 'lactation', 'fenugreek'],
    rating: 4.6,
    reviewCount: 98,
  },
  {
    name: 'Oat Milk Lactation Booster',
    description: 'Organic oat milk powder enriched with lactation herbs. High in beta-glucan to support milk production. Creamy vanilla flavor. Mix with water for instant oat milk. Dairy-free, gluten-free. 340g powder.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://tse3.mm.bing.net/th/id/OIP.qZkPDxKuXvl3hqMp0zWLdwHaIo?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 60,
    vendor: 'Mother\'s Milk Co',
    isOrganic: true,
    tags: ['oats', 'milk-alternative', 'lactation', 'dairy-free'],
    rating: 4.5,
    reviewCount: 67,
  },
  {
    name: 'Lactation Energy Bites',
    description: 'Ready-to-eat organic energy balls with oats, dates, almond butter, flaxseed, and brewers yeast. Convenient lactation snacks packed with nutrients. Gluten-free, vegan. Pack of 12 bites.',
    price: randomPrice(),
    category: 'Lactation Support',
    images: ['https://i0.wp.com/vigoritout.com/wp-content/uploads/2019/02/www.VigorItOut.com-4.jpg?resize=665%2C997&ssl=1'],
    stock: 75,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['snacks', 'energy', 'lactation', 'vegan'],
    rating: 4.8,
    reviewCount: 156,
  },

  // === HEALING HERBS & TEAS (10 products) ===
  {
    name: 'Red Raspberry Leaf Tea',
    description: 'Organic red raspberry leaf tea for uterine toning and postpartum recovery. Rich in vitamins and minerals. Supports uterine healing after delivery. Traditional postpartum herb. 50 biodegradable tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://m.media-amazon.com/images/I/71Q3llaCe+L._SL1500_.jpg'],
    stock: 95,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    isFeatured: true,
    tags: ['raspberry-leaf', 'uterine', 'recovery', 'tea'],
    rating: 4.7,
    reviewCount: 189,
  },
  {
    name: 'Chamomile Relaxation Tea',
    description: 'Premium organic chamomile flowers for stress relief and better sleep. Gentle, calming herb safe for breastfeeding. Helps with postpartum anxiety and promotes relaxation. 40 pyramid tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://tse3.mm.bing.net/th/id/OIP.tWRYKWrGfzoy5HiKdmRfzAHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 110,
    vendor: 'Mother Nature Teas',
    isOrganic: true,
    tags: ['chamomile', 'sleep', 'anxiety', 'relaxation'],
    rating: 4.8,
    reviewCount: 234,
  },
  {
    name: 'Nettle Leaf Tea',
    description: 'Organic stinging nettle leaf tea, rich in iron, calcium, and vitamins. Supports postpartum nutrition and milk production. Naturally replenishes minerals lost during pregnancy. Earthy, mild flavor. 50 tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://tse1.mm.bing.net/th/id/OIP.9QY0EUvBE6J8p4oOAZwoZwHaHa?cb=ucfimg2&ucfimg=1&w=500&h=500&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 80,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['nettle', 'iron', 'minerals', 'nutrition'],
    rating: 4.6,
    reviewCount: 145,
  },
  {
    name: 'Ginger Root Tea',
    description: 'Organic ginger root tea for digestive support and nausea relief. Anti-inflammatory properties support postpartum healing. Warming and energizing. Can help with postpartum digestive issues. 30 tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://tse2.mm.bing.net/th/id/OIP.mzGAHo-766N_HC61akHJCAHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 100,
    vendor: 'Mother Nature Teas',
    isOrganic: true,
    tags: ['ginger', 'digestion', 'nausea', 'anti-inflammatory'],
    rating: 4.5,
    reviewCount: 98,
  },
  {
    name: 'Lavender Stress Relief Tea',
    description: 'Organic lavender flower tea for stress relief and emotional balance. Gentle, aromatic herb that promotes relaxation and better sleep. Helps with postpartum mood swings. Naturally caffeine-free. 30 tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://tse3.mm.bing.net/th/id/OIP.38oYb-VvmqKpeALq2w9s6QHaKr?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 85,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['lavender', 'stress', 'mood', 'sleep'],
    rating: 4.7,
    reviewCount: 167,
  },
  {
    name: 'Peppermint Digestive Tea',
    description: 'Organic peppermint leaf tea for digestive comfort and mental clarity. Refreshing and energizing without caffeine. Helps with gas, bloating, and digestive discomfort. 40 tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://i5.walmartimages.com/seo/Organic-Peppermint-Tea-Alleviates-Digestive-Discomfort-Pack-of-3-48-Tea-Bags-Total_fe62aa4b-64c4-402f-bf5a-5a4789439b10.4038cea98c025aabb056386e5d419939.jpeg'],
    stock: 95,
    vendor: 'Mother Nature Teas',
    isOrganic: true,
    tags: ['peppermint', 'digestion', 'energy', 'refreshing'],
    rating: 4.6,
    reviewCount: 123,
  },
  {
    name: 'Rooibos Red Tea',
    description: 'Organic South African rooibos tea rich in antioxidants. Naturally caffeine-free and gentle. Contains minerals like iron, calcium, and magnesium. Sweet, smooth flavor. Safe for breastfeeding. 50 tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://tse1.mm.bing.net/th/id/OIP._xuPWIkbdHxb0H-B4t3eEAHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 75,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['rooibos', 'antioxidants', 'minerals', 'caffeine-free'],
    rating: 4.7,
    reviewCount: 134,
  },
  {
    name: 'Turmeric Golden Milk Mix',
    description: 'Organic turmeric latte mix with ginger, cinnamon, and black pepper. Anti-inflammatory golden milk for postpartum healing. Just add warm milk or milk alternative. Sweet, warming spice blend. 200g powder.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://tse1.mm.bing.net/th/id/OIP.6NF8hZ_a23dzEbFtb0fsrQHaHa?cb=ucfimg2&ucfimg=1&w=3568&h=3568&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 65,
    vendor: 'PBMC Organics',
    isOrganic: true,
    isFeatured: true,
    tags: ['turmeric', 'golden-milk', 'anti-inflammatory', 'healing'],
    rating: 4.8,
    reviewCount: 201,
    discount: 10.0,
  },
  {
    name: 'Lemon Balm Mood Tea',
    description: 'Organic lemon balm leaf tea for mood support and stress relief. Traditional herb for emotional balance and relaxation. Gentle, lemony flavor. Supports postpartum emotional wellness. 30 tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://tse2.mm.bing.net/th/id/OIP.ueUjqrUEIrlhFAibUSotLwHaJ3?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 70,
    vendor: 'Mother Nature Teas',
    isOrganic: true,
    tags: ['lemon-balm', 'mood', 'stress', 'emotional-health'],
    rating: 4.5,
    reviewCount: 89,
  },
  {
    name: 'Herbal Postpartum Recovery Blend',
    description: 'Comprehensive herbal tea blend specifically for postpartum recovery. Contains red raspberry leaf, nettle, chamomile, and oatstraw. Supports uterine healing, milk production, and relaxation. 40 tea bags.',
    price: randomPrice(),
    category: 'Healing Herbs & Teas',
    images: ['https://tse2.mm.bing.net/th/id/OIP.akuwId6lODOv8THwHN0S5wHaIL?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 60,
    vendor: 'PBMC Organics',
    isOrganic: true,
    isFeatured: true,
    tags: ['recovery', 'herbs', 'blend', 'comprehensive'],
    rating: 4.9,
    reviewCount: 278,
  },

  // === ORGANIC BODY CARE (15 products) ===
  {
    name: 'Organic Belly Butter',
    description: 'Rich, luxurious organic belly butter with shea butter, cocoa butter, and vitamin E. Helps fade stretch marks and restore skin elasticity. Deeply moisturizes postpartum belly skin. Unscented for sensitive skin. 240ml jar.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://tse4.mm.bing.net/th/id/OIP.k3pDSosmc-9eIWrTmzFvyAHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 70,
    vendor: 'Mother Earth Body',
    isOrganic: true,
    isFeatured: true,
    tags: ['stretch-marks', 'belly', 'moisturizer', 'skin-care'],
    rating: 4.7,
    reviewCount: 156,
    discount: 15.0,
  },
  {
    name: 'Perineal Healing Spray',
    description: 'Organic herbal spray with witch hazel, aloe vera, and lavender essential oil. Provides cooling relief for perineal tears and episiotomies. Anti-inflammatory and antimicrobial. Soothing, healing formula. 120ml spray bottle.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://tse1.mm.bing.net/th/id/OIP.svdZZVZyeMck5EmCvqSqxAHaIt?cb=ucfimg2&ucfimg=1&w=828&h=974&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 85,
    vendor: 'PBMC Organics',
    isOrganic: true,
    isFeatured: true,
    tags: ['perineal', 'healing', 'spray', 'relief'],
    rating: 4.8,
    reviewCount: 289,
  },
  {
    name: 'Nipple Cream',
    description: 'Organic lanolin-free nipple cream with calendula, coconut oil, and shea butter. Soothes and heals sore, cracked nipples. Safe for baby - no need to wash off before nursing. Hypoallergenic. 60ml tube.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://i5.walmartimages.com/seo/Nipple-Moist-Cream-Relieves-Dry-Skin-Moisturizing-Plant-Ingredients-Breastfeeding-Nipple-Cream-25g_706fd25d-ed63-4003-9162-10728e8bf644.9db47db216d911ca9363aff837c0c68d.jpeg'],
    stock: 90,
    vendor: 'Mother Earth Body',
    isOrganic: true,
    tags: ['nipple-care', 'breastfeeding', 'healing', 'calendula'],
    rating: 4.9,
    reviewCount: 342,
  },
  {
    name: 'C-Section Scar Healing Oil',
    description: 'Organic healing oil blend with rosehip, tamanu, and vitamin E. Reduces scar appearance and promotes healthy healing. Lightweight, fast-absorbing. Safe to use after incision has closed. 30ml bottle.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://tse3.mm.bing.net/th/id/OIP.Ek-tZfwPEJf2KPLuZ9XORwAAAA?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 65,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['c-section', 'scar', 'healing', 'rosehip'],
    rating: 4.7,
    reviewCount: 178,
  },
  {
    name: 'Organic Stretch Mark Oil',
    description: 'Nourishing oil blend with argan, jojoba, and sweet almond oil. Improves skin elasticity and reduces stretch mark appearance. Light, non-greasy formula. Contains neroli and lavender essential oils. 100ml bottle.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://tse1.mm.bing.net/th/id/OIP.QyzM-a-Ojj6TfOXlt1CuvwHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 75,
    vendor: 'Mother Earth Body',
    isOrganic: true,
    tags: ['stretch-marks', 'oil', 'elasticity', 'skin-care'],
    rating: 4.6,
    reviewCount: 134,
  },
  {
    name: 'Postpartum Bath Soak',
    description: 'Organic herbal bath soak with Epsom salt, sea salt, lavender, and calendula. Promotes healing, reduces swelling, and provides relaxation. Soothing for perineal tears and general soreness. 500g pouch.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://th.bing.com/th/id/R.a4d1f72d980228fed7ca48c877f303f0?rik=m3uT3sCb02T74g&riu=http%3a%2f%2fmumbubhub.co.uk%2fcdn%2fshop%2ffiles%2fPospartumBathSoak.jpg%3fv%3d1695985069&ehk=g%2fJN5b3aR73TeT4MTXJ2C1a3PSCFdIlM0q2y4klKm1Q%3d&risl=&pid=ImgRaw&r=0'],
    stock: 55,
    vendor: 'PBMC Organics',
    isOrganic: true,
    isFeatured: true,
    tags: ['bath-soak', 'healing', 'relaxation', 'herbs'],
    rating: 4.8,
    reviewCount: 223,
  },
  {
    name: 'Organic Body Lotion',
    description: 'Lightweight organic body lotion with aloe vera, shea butter, and jojoba oil. Deeply hydrates postpartum skin without feeling greasy. Unscented and hypoallergenic. Safe for nursing mothers. 250ml pump bottle.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://i.etsystatic.com/15397898/r/il/847c99/3162989665/il_fullxfull.3162989665_n0il.jpg'],
    stock: 80,
    vendor: 'Mother Earth Body',
    isOrganic: true,
    tags: ['lotion', 'moisturizer', 'hydration', 'unscented'],
    rating: 4.5,
    reviewCount: 98,
  },
  {
    name: 'Postpartum Padsicles Kit',
    description: 'DIY padsicles kit with organic witch hazel, aloe vera gel, and lavender essential oil. Make your own soothing cold compress pads for perineal relief. Includes recipe card and instructions. Supplies for 10 padsicles.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://i.pinimg.com/originals/09/83/36/098336aa345989c1914f9b2f4fa05c71.png'],
    stock: 60,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['padsicles', 'perineal', 'relief', 'diy'],
    rating: 4.7,
    reviewCount: 167,
  },
  {
    name: 'Organic Hand Cream',
    description: 'Fast-absorbing organic hand cream for frequent hand-washing new mothers. Contains shea butter, calendula, and chamomile. Repairs dry, cracked hands. Non-greasy formula. Unscented. 75ml tube.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://m.media-amazon.com/images/I/71j-jiYZJ0S._AC_SL1500_.jpg'],
    stock: 100,
    vendor: 'Mother Earth Body',
    isOrganic: true,
    tags: ['hand-cream', 'dry-skin', 'repair', 'unscented'],
    rating: 4.6,
    reviewCount: 112,
  },
  {
    name: 'Organic Lip Balm',
    description: 'Nourishing organic lip balm with beeswax, coconut oil, and vitamin E. Heals dry, chapped lips. Unscented and unflavored. Safe for breastfeeding mothers. Pack of 3 tubes (4.25g each).',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://homesteadandchill.com/wp-content/uploads/2020/09/organic-lip-balm-3-pack-feature.jpeg'],
    stock: 120,
    vendor: 'Mother Earth Body',
    isOrganic: true,
    tags: ['lip-balm', 'dry-lips', 'healing', 'beeswax'],
    rating: 4.5,
    reviewCount: 87,
    discount: 20.0,
  },
  {
    name: 'Organic Massage Oil',
    description: 'Relaxing massage oil blend with sweet almond, jojoba, and lavender. Perfect for postpartum massage to relieve muscle tension. Can also be used for infant massage. Lightweight, non-staining. 120ml bottle.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://tse2.mm.bing.net/th/id/OIP.8rxmLJKqDFO3we-Y1DCvqQHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 70,
    vendor: 'PBMC Organics',
    isOrganic: true,
    tags: ['massage-oil', 'relaxation', 'lavender', 'muscle-relief'],
    rating: 4.7,
    reviewCount: 145,
  },
  {
    name: 'Belly Wrap Support Band',
    description: 'Organic cotton postpartum belly wrap for gentle abdominal support. Helps with diastasis recti and provides back support. Breathable, adjustable fabric. Promotes better posture. One size fits most.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://i5.walmartimages.com/asr/77312aa3-9749-44ed-ba65-7202614857d9.8ca48495ceb394a07870031901043171.jpeg?odnHeight=450&odnWidth=450&odnBg=ffffff'],
    stock: 45,
    vendor: 'Mother Support',
    isOrganic: true,
    tags: ['belly-wrap', 'support', 'diastasis-recti', 'cotton'],
    rating: 4.6,
    reviewCount: 189,
  },
  {
    name: 'Organic Deodorant',
    description: 'Natural aluminum-free deodorant with coconut oil, shea butter, and essential oils. Keeps you fresh without harsh chemicals. Safe for breastfeeding. Lavender-vanilla scent or unscented. 75g stick.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://th.bing.com/th/id/R.8b8922c7b996932ef21ef79e6dc58147?rik=SqG%2bYAS4adQvYQ&riu=http%3a%2f%2fcdn.shopify.com%2fs%2ffiles%2f1%2f1538%2f9493%2fproducts%2fTangerine-1_1024x1024.jpg%3fv%3d1571345214&ehk=62WKzb8HjFdiHputINoNts%2fbrqzgGsSF8ZitC0wpedc%3d&risl=&pid=ImgRaw&r=0'],
    stock: 95,
    vendor: 'Mother Earth Body',
    isOrganic: true,
    tags: ['deodorant', 'natural', 'aluminum-free', 'safe'],
    rating: 4.4,
    reviewCount: 76,
  },
  {
    name: 'Sitz Bath Herbs',
    description: 'Organic herbal blend for sitz baths with calendula, lavender, witch hazel bark, and comfrey. Promotes perineal healing and reduces swelling. Pre-portioned sachets for convenience. 10 bath sachets.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://tse3.mm.bing.net/th/id/OIP.80puP319zeI6MNbYW9-H2QHaLK?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 65,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['sitz-bath', 'perineal', 'healing', 'herbs'],
    rating: 4.8,
    reviewCount: 234,
  },
  {
    name: 'Organic Face Serum',
    description: 'Lightweight organic face serum with rosehip oil, vitamin C, and hyaluronic acid. Addresses postpartum skin changes, dark spots, and dullness. Restores radiance. Non-comedogenic. 30ml dropper bottle.',
    price: randomPrice(),
    category: 'Organic Body Care',
    images: ['https://tse3.mm.bing.net/th/id/OIP.eNX-6caGQp295TGBezT2cgHaJQ?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 50,
    vendor: 'Mother Earth Body',
    isOrganic: true,
    isFeatured: true,
    tags: ['face-serum', 'vitamin-c', 'rosehip', 'skin-care'],
    rating: 4.7,
    reviewCount: 123,
  },

  // === TRADITIONAL POSTPARTUM FOODS (15 products) ===
  {
    name: 'Pure Desi Ghee ',
    description: 'Premium quality pure desi ghee made from organic cow milk. Rich in omega-3 fatty acids, vitamins A, D, E, and K. Essential for postpartum healing, lactation support, and joint lubrication. Traditional Ayurvedic superfood. 500g glass jar.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://tse3.mm.bing.net/th/id/OIP.VHxuNjB1htRTgB72A20NfAHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 80,
    vendor: 'Desi Traditions',
    isOrganic: true,
    isFeatured: true,
    tags: ['ghee', 'clarified-butter', 'traditional', 'lactation', 'healing'],
    rating: 4.9,
    reviewCount: 245,
    discount: 10.0,
  },
  {
    name: 'Panjiri Postpartum Mix',
    description: 'Traditional panjiri made with whole wheat flour, desi ghee, almonds, cashews, coconut, melon seeds, and jaggery. Powerful energy booster for new mothers. Promotes lactation and postpartum recovery. Ready to eat. 500g pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://tse3.mm.bing.net/th/id/OIP.M1XMGBCeYsMQ865qh_azzwHaJ4?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 60,
    vendor: 'Desi Traditions',
    isOrganic: true,
    isFeatured: true,
    tags: ['panjiri', 'postpartum', 'energy', 'lactation', 'traditional'],
    rating: 4.8,
    reviewCount: 198,
    discount: 15.0,
  },
  {
    name: 'Goond Katira ',
    description: 'Pure organic goond katira  for postpartum strength and recovery. Natural coolant that helps with body heat regulation. Strengthens back and joints. Mix with milk or make ladoos. 250g pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://tse4.mm.bing.net/th/id/OIP.ml0ygx6GvPOmfEBNr7jsiQHaHa?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 70,
    vendor: 'Heritage Foods',
    isOrganic: true,
    tags: ['goond', 'edible-gum', 'postpartum', 'joints', 'strength'],
    rating: 4.7,
    reviewCount: 156,
  },
  {
    name: 'Gondh Ladoo ',
    description: 'Handmade gondh ladoos with edible gum, wheat flour, desi ghee, almonds, cashews, dates, and jaggery. Traditional postpartum superfood for strength and warmth. Helps heal joints and back pain. 12 pieces per box.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://tse2.mm.bing.net/th/id/OIP.nEWKWAo6-3SDuZY-KpupqQHaE5?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 50,
    vendor: 'Desi Traditions',
    isOrganic: true,
    isFeatured: true,
    tags: ['gondh-ladoo', 'ladoo', 'postpartum', 'strength', 'traditional'],
    rating: 4.9,
    reviewCount: 234,
    discount: 12.0,
  },
  {
    name: 'Dried Coconut Powder ',
    description: 'Fresh organic dried coconut powder (copra powder). Rich in healthy fats, fiber, and minerals. Perfect for panjiri, ladoos, or adding to milk. Boosts energy and supports lactation. 500g resealable pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://tse3.mm.bing.net/th/id/OIP.0ihrIpNlFtqrBDdIj7NqYQHaI2?cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 85,
    vendor: 'Heritage Foods',
    isOrganic: true,
    tags: ['coconut', 'nariyal', 'powder', 'energy', 'lactation'],
    rating: 4.6,
    reviewCount: 142,
  },
  {
    name: 'Methi Dana ',
    description: 'Premium organic fenugreek seeds for lactation support. Natural galactagogue that increases milk supply. Rich in iron and vitamins. Can be soaked, sprouted, or added to meals. 250g pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://th.bing.com/th/id/R.b2185c80dc64ba51ef23333825c4e678?rik=b14KRh0wWPiYtw&riu=http%3a%2f%2forganicles.pk%2fcdn%2fshop%2ffiles%2fmethi_dana_1024x1024.jpg%3fv%3d1728459897&ehk=3batdoybBOQiUQkjU%2f56TFjpUP3xSrvfsRoA2aZ17N4%3d&risl=&pid=ImgRaw&r=0'],
    stock: 95,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['methi', 'fenugreek', 'lactation', 'milk-supply', 'seeds'],
    rating: 4.8,
    reviewCount: 187,
  },
  {
    name: 'Saunf (Fennel Seeds)',
    description: 'Premium organic fennel seeds for digestion and lactation. Natural digestive aid that reduces gas and colic in babies through breast milk. Sweetly aromatic. 250g pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://th.bing.com/th?id=OIF.xxbbW%2BsQttrBSYo92BzMNg&cb=ucfimg2&ucfimg=1&rs=1&pid=ImgDetMain&o=7&rm=3'],
    stock: 90,
    vendor: 'Heritage Foods',
    isOrganic: true,
    tags: ['saunf', 'fennel', 'digestion', 'lactation', 'seeds'],
    rating: 4.7,
    reviewCount: 165,
  },
  {
    name: 'Ajwain (Carom Seeds)',
    description: 'Pure organic ajwain seeds for postpartum digestion and gas relief. Helps with uterine recovery and reduces bloating. Traditional remedy for new mothers. Strong aromatic flavor. 200g pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://m.media-amazon.com/images/I/71-0nB4VvTL._SX679_.jpg', 'https://m.media-amazon.com/images/I/81Vbp3J2xrL._SX679_.jpg'],
    stock: 75,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['ajwain', 'carom-seeds', 'digestion', 'postpartum', 'gas-relief'],
    rating: 4.6,
    reviewCount: 134,
  },
  {
    name: 'Organic Dates (Khajoor)',
    description: 'Premium organic Medjool dates rich in iron, fiber, and natural sugars. Essential for postpartum energy and blood building. Helps with constipation and milk production. 500g premium quality.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://m.media-amazon.com/images/I/71lxJv9yUcL._SX679_.jpg', 'https://m.media-amazon.com/images/I/71oGzTpRe2L._SX679_.jpg'],
    stock: 70,
    vendor: 'Desi Traditions',
    isOrganic: true,
    tags: ['dates', 'khajoor', 'iron', 'energy', 'lactation'],
    rating: 4.8,
    reviewCount: 176,
  },
  {
    name: 'Almond Powder (Badam)',
    description: 'Fresh organic almond powder made from premium California almonds. Rich in protein, healthy fats, and vitamin E. Mix with milk for postpartum strength. Perfect for ladoos and panjiri. 400g pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://m.media-amazon.com/images/I/71fJCvVh4QL._SX679_.jpg', 'https://m.media-amazon.com/images/I/71WA7jX2RCL._SX679_.jpg'],
    stock: 65,
    vendor: 'Heritage Foods',
    isOrganic: true,
    tags: ['almond', 'badam', 'powder', 'protein', 'strength'],
    rating: 4.7,
    reviewCount: 154,
  },
  {
    name: 'Ginger Powder (Adrak)',
    description: 'Pure organic ginger powder for warmth and digestion. Anti-inflammatory properties help with postpartum recovery. Boosts immunity and circulation. Add to tea, milk, or meals. 200g pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://m.media-amazon.com/images/I/61C5GsgG0ML._SX679_.jpg', 'https://m.media-amazon.com/images/I/71v3TXU3XmL._SX679_.jpg'],
    stock: 80,
    vendor: 'Herbal Wellness',
    isOrganic: true,
    tags: ['ginger', 'adrak', 'powder', 'digestion', 'immunity'],
    rating: 4.6,
    reviewCount: 128,
  },
  {
    name: 'Turmeric Powder (Haldi)',
    description: 'Premium organic turmeric powder with high curcumin content. Powerful anti-inflammatory for postpartum healing. Supports immunity and reduces inflammation. 250g pure turmeric.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://m.media-amazon.com/images/I/71RrD8cXzZL._SX679_.jpg', 'https://m.media-amazon.com/images/I/71Fm4SQZrWL._SX679_.jpg'],
    stock: 90,
    vendor: 'Heritage Foods',
    isOrganic: true,
    tags: ['turmeric', 'haldi', 'anti-inflammatory', 'healing', 'immunity'],
    rating: 4.8,
    reviewCount: 201,
  },
  {
    name: 'Jaggery (Gur)',
    description: 'Organic unrefined jaggery rich in iron and minerals. Healthier alternative to sugar for postpartum mothers. Purifies blood and boosts hemoglobin. Perfect for ladoos and panjiri. 500g block.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://m.media-amazon.com/images/I/71vtQQ8fhUL._SX679_.jpg', 'https://m.media-amazon.com/images/I/71K-Tr-hgYL._SX679_.jpg'],
    stock: 75,
    vendor: 'Desi Traditions',
    isOrganic: true,
    tags: ['jaggery', 'gur', 'iron', 'natural-sweetener', 'blood-purifier'],
    rating: 4.7,
    reviewCount: 167,
  },
  {
    name: 'Mixed Dry Fruits (Mewa)',
    description: 'Premium organic mixed dry fruits: almonds, cashews, pistachios, walnuts, raisins. Essential for postpartum nutrition and energy. Rich in proteins, healthy fats, and minerals. 500g luxury mix.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://m.media-amazon.com/images/I/81dqxBnxJBL._SX679_.jpg', 'https://m.media-amazon.com/images/I/91UYrZqkHSL._SX679_.jpg'],
    stock: 60,
    vendor: 'Desi Traditions',
    isOrganic: true,
    isFeatured: true,
    tags: ['dry-fruits', 'mewa', 'nuts', 'energy', 'nutrition'],
    rating: 4.9,
    reviewCount: 212,
    discount: 10.0,
  },
  {
    name: 'Organic Cumin Seeds (Jeera)',
    description: 'Premium organic cumin seeds for digestion and lactation. Helps reduce gas, improve milk supply, and aid postpartum digestion. Essential spice for new mothers. 250g pack.',
    price: randomPrice(),
    category: 'Traditional Foods',
    images: ['https://m.media-amazon.com/images/I/81IgI0K7uJL._SX679_.jpg', 'https://m.media-amazon.com/images/I/71gJM+L6bZL._SX679_.jpg'],
    stock: 85,
    vendor: 'Heritage Foods',
    isOrganic: true,
    tags: ['cumin', 'jeera', 'digestion', 'lactation', 'spices'],
    rating: 4.6,
    reviewCount: 143,
  },
];

// Categories data
const categories = [
  {
    name: 'Vitamins & Supplements',
    description: 'Essential vitamins and supplements for postpartum recovery and wellness',
    icon: '💊',
    status: 'active',
    order: 0,
  },
  {
    name: 'Lactation Support',
    description: 'Natural products to support healthy milk production',
    icon: '🤱',
    status: 'active',
    order: 1,
  },
  {
    name: 'Healing Herbs & Teas',
    description: 'Organic herbal teas for postpartum healing and relaxation',
    icon: '🍵',
    status: 'active',
    order: 2,
  },
  {
    name: 'Organic Body Care',
    description: 'Natural body care products for mother recovery',
    icon: '✨',
    status: 'active',
    order: 3,
  },
  {
    name: 'Traditional Foods',
    description: 'Traditional Pakistani and South Asian postpartum foods for strength and recovery',
    icon: '🍯',
    status: 'active',
    order: 4,
  },
];

// Helper to get products by category
function getProductsByCategory(categoryName) {
  return organicProducts.filter(p => p.category === categoryName);
}

// Seed categories
async function seedCategories() {
  console.log('\n📁 Creating categories...');
  
  const batch = db.batch();
  const categoryIds = {};
  
  for (const category of categories) {
    const ref = db.collection('Categories').doc();
    batch.set(ref, {
      ...category,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    categoryIds[category.name] = ref.id;
  }
  
  await batch.commit();
  console.log(`✅ Created ${categories.length} categories`);
  
  return categoryIds;
}

// Seed products
async function seedProducts(categoryIds) {
  console.log('\n🌱 Starting organic product seeding...\n');

  let totalProducts = 0;
  let batch = db.batch();
  let batchCount = 0;
  const MAX_BATCH_SIZE = 500;

  for (const product of organicProducts) {
    const categoryId = categoryIds[product.category];
    
    if (!categoryId) {
      console.warn(`⚠️  Warning: No category ID found for "${product.category}"`);
      continue;
    }

    // Check for duplicates
    const existingProduct = await db.collection('Products')
      .where('name', '==', product.name)
      .where('vendor', '==', product.vendor)
      .limit(1)
      .get();

    if (!existingProduct.empty) {
      console.log(`  ⏩ Skipping duplicate: ${product.name}`);
      continue;
    }

    // Calculate final price with discount
    const finalPrice = product.discount 
      ? Math.round(product.price * (1 - product.discount / 100))
      : product.price;

    const productRef = db.collection('Products').doc();
    batch.set(productRef, {
      ...product,
      categoryId,
      finalPrice,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    
    batchCount++;
    totalProducts++;

    if (batchCount >= MAX_BATCH_SIZE) {
      await batch.commit();
      console.log(`  ✅ Committed batch of ${batchCount} products`);
      batch = db.batch();
      batchCount = 0;
    }
  }

  if (batchCount > 0) {
    await batch.commit();
    console.log(`  ✅ Committed final batch of ${batchCount} products`);
  }

  console.log(`\n🎉 Successfully added ${totalProducts} organic products!`);
  return totalProducts;
}

// Print product summary by category
function printProductSummary() {
  console.log('\n📋 Product Summary by Category:');
  categories.forEach(category => {
    const products = getProductsByCategory(category.name);
    const featured = products.filter(p => p.isFeatured).length;
    console.log(`  ${category.icon} ${category.name}: ${products.length} products${featured > 0 ? ` (${featured} featured)` : ''}`);
  });
}

// Main execution
async function main() {
  try {
    console.log('🚀 PBMC Marketplace - Organic Postpartum Products Seeder\n');
    console.log('=' .repeat(70));

    // Print summary before seeding
    printProductSummary();

    // Seed categories and get their IDs
    const categoryIds = await seedCategories();
    
    // Seed products using the category IDs
    const totalProducts = await seedProducts(categoryIds);

    console.log('\n' + '='.repeat(70));
    console.log('✨ Seeding complete!\n');
    console.log(`📦 Total Products: ${totalProducts}`);
    console.log('🌿 All products are organic and natural\n');
    console.log('Categories:');
    console.log('  ✓ Vitamins & Supplements (15 products)');
    console.log('  ✓ Lactation Support (10 products)');
    console.log('  ✓ Healing Herbs & Teas (10 products)');
    console.log('  ✓ Organic Body Care (15 products)\n');

    process.exit(0);
  } catch (error) {
    console.error('❌ Error seeding products:', error);
    process.exit(1);
  }
}


// Brand options
const brands = [
  'Organic Desi',
  'Pure Ayurveda',
  'Desi Maa',
  'Natural Khazana',
  'Herbal Care',
  'Organic Pakistan',
  'Pure Desi',
  'Traditional Care',
  'Noor Organic',
  'Sehat Natural'
];

// Size options based on product type
const getSizes = (productName) => {
  const name = productName.toLowerCase();

  if (name.includes('oil') || name.includes('ghee') || name.includes('tel')) {
    return ['100ml', '250ml', '500ml', '1L'];
  } else if (name.includes('powder') || name.includes('flour') || name.includes('seeds')) {
    return ['50g', '100g', '250g', '500g', '1kg'];
  } else if (name.includes('tea') || name.includes('mix')) {
    return ['50g', '100g', '200g'];
  } else if (name.includes('vitamin') || name.includes('supplement') || name.includes('capsule')) {
    return ['30 caps', '60 caps', '90 caps'];
  } else if (name.includes('drops')) {
    return ['15ml', '30ml', '50ml'];
  } else if (name.includes('cream') || name.includes('balm') || name.includes('gel')) {
    return ['50g', '100g', '200g'];
  } else {
    return ['100g', '250g', '500g'];
  }
};

// Generate product variations
function generateProductVariations(baseProduct, category, subcategory) {
  const variations = [];
  const numVariations = 3;
  const sizes = getSizes(baseProduct.name);

  for (let i = 0; i < numVariations; i++) {
    const brand = brands[Math.floor(Math.random() * brands.length)];
    const size = sizes[Math.floor(Math.random() * sizes.length)];

    // Price variation based on size
    let priceMultiplier = 1;
    if (size.includes('1kg') || size.includes('1L') || size.includes('90')) {
      priceMultiplier = 1.3;
    } else if (size.includes('500') || size.includes('60')) {
      priceMultiplier = 1.1;
    } else if (size.includes('50g') || size.includes('30')) {
      priceMultiplier = 0.7;
    }

    const priceVariation = baseProduct.basePrice * priceMultiplier * (0.92 + Math.random() * 0.18);
    const price = Math.round(priceVariation / 50) * 50;

    // Stock variation
    const stock = Math.floor(Math.random() * 150) + 30;

    let productName = `${brand} ${baseProduct.name}`;
    if (i > 0) productName += ` - ${size}`;

    variations.push({
      name: productName,
      description: baseProduct.description,
      price: price,
      category: category,
      subcategory: subcategory,
      stock: stock,
      brand: brand,
      size: i > 0 ? size : null,
      images: [baseProduct.image],
      featured: Math.random() > 0.87,
      rating: Number((4.2 + Math.random() * 0.8).toFixed(1)),
      reviewCount: Math.floor(Math.random() * 180),
      status: 'active',
      sales: Math.floor(Math.random() * 95),
      lowStockThreshold: 10,
      tags: [
        category.toLowerCase().replace(/[^a-z0-9\s]/g, ''),
        subcategory.toLowerCase().replace(/[^a-z0-9\s]/g, ''),
        brand.toLowerCase(),
        'organic',
        'natural',
        'desi',
        'halal',
        'herbal'
      ].filter(tag => tag.length > 0),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  return variations;
}

// Seed products
async function seedProducts() {
  console.log('🌱 Starting organic product seeding...\n');

  let totalProducts = 0;
  let batch = db.batch();
  let batchCount = 0;
  const MAX_BATCH_SIZE = 500;

  for (const product of organicProducts) {
    console.log(`📦 Adding: ${product.name}`);

    const productRef = db.collection('Products').doc();
    batch.set(productRef, {
      ...product,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    batchCount++;
    totalProducts++;

    if (batchCount >= MAX_BATCH_SIZE) {
      await batch.commit();
      console.log(`    ✅ Committed batch of ${batchCount} products`);
      batch = db.batch();
      batchCount = 0;
    }
  }

  if (batchCount > 0) {
    await batch.commit();
    console.log(`    ✅ Committed final batch of ${batchCount} products`);
  }

  console.log(`\n🎉 Successfully added ${totalProducts} organic products!`);
}

// Create categories
async function seedCategories() {
  console.log('\n📁 Creating categories...');

  const categoriesData = categories.map((category, index) => ({
    ...category,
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
    console.log('🚀 PBMC Marketplace - Complete Organic & Desi Products Seeder\n');
    console.log('=' .repeat(70));

    await seedCategories();
    await seedProducts();

    console.log('\n' + '='.repeat(70));
    console.log('✨ Seeding complete!\n');
    console.log('📋 Products Summary:');
    console.log('  ✓ Traditional Postpartum Foods (Panjiri, Gondh Ladoo, Desi Ghee)');
    console.log('  ✓ Organic Herbs & Spices (Methi, Saunf, Ajwain, Turmeric)');
    console.log('  ✓ Vitamins & Supplements (Prenatal, Postnatal, Baby vitamins)');
    console.log('  ✓ Natural Baby Care (Massage oils, Bath products, Healing items)');
    console.log('  ✓ Herbal Teas & Drinks (Lactation teas, Wellness teas)');
    console.log('  ✓ Organic Skincare (Mother care, Face & body products)\n');
    console.log('🌿 All products are organic, halal, and traditional\n');

    process.exit(0);
  } catch (error) {
    console.error('❌ Error seeding products:', error);
    process.exit(1);
  }
}

main();
