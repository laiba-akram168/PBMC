/**
 * PBMC Marketplace - Complete Organic & Desi Products Seeding Script
 * Comprehensive collection of traditional postpartum foods, herbs, vitamins, and baby care
 * Run: node seed-organic-products.js
 */

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./pbmc-fd391-firebase-adminsdk-fbsvc-91a6693a3f.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

// Complete Product Categories with Organic/Desi Focus
const productCategories = {
  'Traditional Postpartum Foods': {
    icon: '🥘',
    subcategories: {
      'Energy & Recovery Foods': [
        { name: 'Panjiri (Traditional Mix)', basePrice: 1500, description: 'Traditional Pakistani postpartum dry fruit and nut mixture with whole wheat flour, ghee, and jaggery for strength and lactation', image: 'https://images.unsplash.com/photo-1599599810769-bcde5a160d32?w=800' },
        { name: 'Gondh Ladoo (Edible Gum Balls)', basePrice: 1800, description: 'Energy balls made with gondh (edible gum), dry fruits, ghee, and jaggery for postpartum recovery and bone strength', image: 'https://images.unsplash.com/photo-1582169296194-e4d644c48063?w=800' },
        { name: 'Ajwain Panjiri', basePrice: 1400, description: 'Panjiri with carom seeds for digestion and lactation support', image: 'https://images.unsplash.com/photo-1599599810769-bcde5a160d32?w=800' },
        { name: 'Methi Ladoo (Fenugreek Balls)', basePrice: 1600, description: 'Sweet ladoos with fenugreek seeds to boost milk supply naturally', image: 'https://images.unsplash.com/photo-1582169296194-e4d644c48063?w=800' },
        { name: 'Badam Pak (Almond Halwa)', basePrice: 2200, description: 'Rich almond-based sweet for energy and nourishment', image: 'https://images.unsplash.com/photo-1571115177098-24ec42ed204d?w=800' },
        { name: 'Gajar Ka Halwa (Carrot Dessert)', basePrice: 1200, description: 'Nutritious carrot halwa with ghee and dry fruits', image: 'https://images.unsplash.com/photo-1606491956689-2ea866880c84?w=800' },
        { name: 'Dry Fruit Mix (Premium)', basePrice: 2500, description: 'Premium almonds, cashews, pistachios, walnuts, and dates for nursing mothers', image: 'https://images.unsplash.com/photo-1508747703725-719777637510?w=800' },
        { name: 'Dates (Khajoor)', basePrice: 900, description: 'Organic Medjool dates for energy and iron', image: 'https://images.unsplash.com/photo-1587049352846-4a222e784589?w=800' },
      ],
      'Pure Ghee & Oils': [
        { name: 'Pure Desi Ghee (Organic)', basePrice: 2800, description: 'Organic grass-fed cow ghee, traditionally made for cooking and postpartum massage', image: 'https://images.unsplash.com/photo-1628088062854-d1870b4553da?w=800' },
        { name: 'Buffalo Ghee (Pure)', basePrice: 3200, description: 'Rich and pure buffalo ghee for traditional healing', image: 'https://images.unsplash.com/photo-1628088062854-d1870b4553da?w=800' },
        { name: 'A2 Desi Cow Ghee', basePrice: 3500, description: 'Premium A2 cow ghee from desi breed cows', image: 'https://images.unsplash.com/photo-1628088062854-d1870b4553da?w=800' },
        { name: 'Mustard Oil (Sarson Ka Tel)', basePrice: 800, description: 'Cold-pressed mustard oil for baby massage and mother recovery', image: 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=800' },
        { name: 'Coconut Oil (Virgin Organic)', basePrice: 1200, description: 'Pure virgin coconut oil for skin, hair, and massage', image: 'https://images.unsplash.com/photo-1527714147753-4fde36f56202?w=800' },
        { name: 'Almond Oil (Badam Roghan)', basePrice: 1500, description: 'Sweet almond oil for baby massage and mother skin', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
        { name: 'Olive Oil (Extra Virgin)', basePrice: 1800, description: 'Cold-pressed olive oil for massage and cooking', image: 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=800' },
        { name: 'Sesame Oil (Til Ka Tel)', basePrice: 900, description: 'Pure sesame oil for warmth and massage', image: 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=800' },
      ],
    }
  },
  'Organic Herbs & Spices': {
    icon: '🌿',
    subcategories: {
      'Lactation Boosters': [
        { name: 'Methi Dana (Fenugreek Seeds)', basePrice: 450, description: 'Organic fenugreek seeds to naturally increase breast milk supply', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Saunf (Fennel Seeds)', basePrice: 500, description: 'Premium fennel seeds for lactation and baby colic relief', image: 'https://images.unsplash.com/photo-1596040033229-a0b3b1c1c6f8?w=800' },
        { name: 'Ajwain (Carom Seeds)', basePrice: 400, description: 'Carom seeds for digestion, gas relief, and milk production', image: 'https://images.unsplash.com/photo-1596040033229-a0b3b1c1c6f8?w=800' },
        { name: 'Jeera (Cumin Seeds)', basePrice: 350, description: 'Cumin seeds for lactation and digestive health', image: 'https://images.unsplash.com/photo-1596040033229-a0b3b1c1c6f8?w=800' },
        { name: 'Kalonji (Black Seeds)', basePrice: 600, description: 'Black seeds (Nigella) for immunity and healing', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Shatavari Powder (Organic)', basePrice: 1200, description: 'Ayurvedic herb known as the queen of herbs for women health and lactation', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Blessed Thistle', basePrice: 850, description: 'Traditional herb for milk production', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
      ],
      'Healing Herbs': [
        { name: 'Turmeric Powder (Haldi)', basePrice: 700, description: 'Organic turmeric for anti-inflammatory healing and immunity', image: 'https://images.unsplash.com/photo-1615485500834-bc10199bc006?w=800' },
        { name: 'Ginger Powder (Sonth)', basePrice: 550, description: 'Dried ginger powder for warmth and digestion', image: 'https://images.unsplash.com/photo-1615485500834-bc10199bc006?w=800' },
        { name: 'Cinnamon Powder (Dalchini)', basePrice: 650, description: 'Pure cinnamon for blood sugar and warmth', image: 'https://images.unsplash.com/photo-1596040033229-a0b3b1c1c6f8?w=800' },
        { name: 'Gond Katira (Tragacanth Gum)', basePrice: 900, description: 'Natural cooling agent for postpartum recovery and summer health', image: 'https://images.unsplash.com/photo-1587735243615-c03f25aaff15?w=800' },
        { name: 'Ashwagandha Powder', basePrice: 1100, description: 'Adaptogenic herb for stress relief and energy', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Moringa Powder (Sohanjna)', basePrice: 950, description: 'Nutrient-rich superfood for lactation and immunity', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Triphala Powder', basePrice: 800, description: 'Three-fruit blend for digestion and detox', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Neem Powder', basePrice: 550, description: 'Antibacterial herb for immunity', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Tulsi Powder (Holy Basil)', basePrice: 600, description: 'Sacred herb for immunity and stress', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Brahmi Powder', basePrice: 950, description: 'Brain tonic for memory and calm', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
      ],
    }
  },
  'Vitamins & Supplements': {
    icon: '💊',
    subcategories: {
      'Prenatal & Postnatal': [
        { name: 'Prenatal Multivitamin', basePrice: 2200, description: 'Complete prenatal vitamin with folic acid, iron, calcium, and DHA for pregnancy', image: 'https://images.unsplash.com/photo-1550572017-4e6eb7f6c2c6?w=800' },
        { name: 'Postnatal Vitamin', basePrice: 2200, description: 'Comprehensive postnatal vitamin for breastfeeding mothers with extra B vitamins', image: 'https://images.unsplash.com/photo-1550572017-4e6eb7f6c2c6?w=800' },
        { name: 'Folic Acid 400mcg', basePrice: 800, description: 'Essential folic acid for pregnancy and breastfeeding', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
        { name: 'Iron + Vitamin C', basePrice: 1200, description: 'Iron supplement with vitamin C for better absorption and energy', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
        { name: 'Calcium + Vitamin D3', basePrice: 1400, description: 'Bone health support for mother and baby development', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
        { name: 'DHA Omega-3 (Algae)', basePrice: 2500, description: 'Vegan DHA from algae for brain development and lactation', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
        { name: 'Fish Oil Omega-3', basePrice: 2200, description: 'High-quality fish oil for DHA and EPA', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
      ],
      'Mother\'s Health': [
        { name: 'Vitamin B Complex', basePrice: 1100, description: 'B vitamins for energy, mood, and milk production', image: 'https://images.unsplash.com/photo-1550572017-4e6eb7f6c2c6?w=800' },
        { name: 'Vitamin D3 5000 IU', basePrice: 1300, description: 'High-potency vitamin D for immunity and bone health', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
        { name: 'Magnesium Citrate', basePrice: 1200, description: 'Magnesium for muscle relaxation, sleep, and constipation relief', image: 'https://images.unsplash.com/photo-1550572017-4e6eb7f6c2c6?w=800' },
        { name: 'Zinc Supplement', basePrice: 900, description: 'Zinc for immunity and wound healing', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
        { name: 'Lactation Protein Powder', basePrice: 3800, description: 'Plant-based protein with lactation herbs for nursing mothers', image: 'https://images.unsplash.com/photo-1579722821273-0f6c7d44362f?w=800' },
        { name: 'Collagen Peptides', basePrice: 3200, description: 'Grass-fed collagen for skin, hair, and joint recovery', image: 'https://images.unsplash.com/photo-1579722821273-0f6c7d44362f?w=800' },
        { name: 'Biotin (Hair, Skin, Nails)', basePrice: 1000, description: 'Biotin for postpartum hair loss and nail strength', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
        { name: 'Vitamin C 1000mg', basePrice: 900, description: 'Immune support and collagen production', image: 'https://images.unsplash.com/photo-1584308972272-9e4e7685e80f?w=800' },
        { name: 'Evening Primrose Oil', basePrice: 1500, description: 'Omega-6 for hormonal balance', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
      ],
      'Baby Supplements': [
        { name: 'Baby Vitamin D Drops', basePrice: 1200, description: 'Essential vitamin D drops for breastfed babies (400 IU)', image: 'https://images.unsplash.com/photo-1584556326961-c6a226d310d2?w=800' },
        { name: 'Baby Probiotic Drops', basePrice: 1800, description: 'Infant probiotics for digestive health and colic relief', image: 'https://images.unsplash.com/photo-1584556326961-c6a226d310d2?w=800' },
        { name: 'Baby Iron Drops', basePrice: 1100, description: 'Gentle iron drops for babies 6+ months', image: 'https://images.unsplash.com/photo-1584556326961-c6a226d310d2?w=800' },
        { name: 'Gripe Water (Herbal)', basePrice: 650, description: 'Natural herbal gripe water for colic and gas relief', image: 'https://images.unsplash.com/photo-1584556326961-c6a226d310d2?w=800' },
        { name: 'Baby DHA Drops', basePrice: 1400, description: 'Brain development DHA for infants', image: 'https://images.unsplash.com/photo-1584556326961-c6a226d310d2?w=800' },
      ],
    }
  },
  'Natural Baby Care': {
    icon: '👶',
    subcategories: {
      'Massage Oils': [
        { name: 'Baby Massage Oil (Mustard)', basePrice: 650, description: 'Traditional mustard oil for daily baby massage', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
        { name: 'Baby Massage Oil (Coconut)', basePrice: 750, description: 'Organic virgin coconut oil for gentle massage', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
        { name: 'Baby Massage Oil (Almond)', basePrice: 1200, description: 'Sweet almond oil for sensitive baby skin', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
        { name: 'Baby Massage Oil (Olive)', basePrice: 1100, description: 'Extra virgin olive oil for baby massage and cradle cap', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
        { name: 'Ayurvedic Baby Oil', basePrice: 900, description: 'Herbal oil blend with brahmi and ashwagandha for growth', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
        { name: 'Til Oil (Sesame) Baby Massage', basePrice: 800, description: 'Warming sesame oil for winter massage', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
      ],
      'Natural Bath Products': [
        { name: 'Ubtan Powder (Baby)', basePrice: 600, description: 'Traditional herbal powder with turmeric, gram flour, and sandalwood for baby bath', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Besan (Gram Flour)', basePrice: 300, description: 'Pure gram flour as natural cleanser for baby skin', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Multani Mitti (Fuller Earth)', basePrice: 400, description: 'Natural clay for gentle cleansing and cooling', image: 'https://images.unsplash.com/photo-1596755389378-c31d21fd1273?w=800' },
        { name: 'Neem Leaves Powder', basePrice: 550, description: 'Antibacterial neem powder for bath water', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Rose Water (Gulab Jal)', basePrice: 500, description: 'Pure rose water for baby skin and cooling', image: 'https://images.unsplash.com/photo-1596755389378-c31d21fd1273?w=800' },
        { name: 'Sandalwood Powder (Chandan)', basePrice: 1400, description: 'Pure sandalwood powder for skin care and cooling', image: 'https://images.unsplash.com/photo-1596755389378-c31d21fd1273?w=800' },
        { name: 'Organic Baby Soap (Neem & Tulsi)', basePrice: 500, description: 'Handmade herbal soap with neem and tulsi', image: 'https://images.unsplash.com/photo-1585255318859-f5c15f4cffe9?w=800' },
        { name: 'Organic Baby Shampoo', basePrice: 650, description: 'Tear-free natural shampoo with chamomile', image: 'https://images.unsplash.com/photo-1585255318859-f5c15f4cffe9?w=800' },
      ],
      'Natural Healing': [
        { name: 'Diaper Rash Cream (Herbal)', basePrice: 750, description: 'Natural zinc oxide cream with calendula and neem', image: 'https://images.unsplash.com/photo-1556228852-80eb8a0547e0?w=800' },
        { name: 'Aloe Vera Gel (Pure)', basePrice: 650, description: 'Organic aloe gel for rashes and skin soothing', image: 'https://images.unsplash.com/photo-1596755389378-c31d21fd1273?w=800' },
        { name: 'Organic Honey (Raw)', basePrice: 1400, description: 'Pure raw honey for immunity (12+ months only)', image: 'https://images.unsplash.com/photo-1587049352846-4a222e784589?w=800' },
        { name: 'Kohl/Surma (Lead-free)', basePrice: 400, description: 'Natural kajal for baby eyes (ensure lead-free certification)', image: 'https://images.unsplash.com/photo-1631214524020-7e18db9a8f92?w=800' },
        { name: 'Baby Nasal Drops (Saline)', basePrice: 450, description: 'Natural saline drops for congestion', image: 'https://images.unsplash.com/photo-1584556326961-c6a226d310d2?w=800' },
        { name: 'Teething Gel (Natural)', basePrice: 700, description: 'Herbal teething relief gel', image: 'https://images.unsplash.com/photo-1556228852-80eb8a0547e0?w=800' },
      ],
    }
  },
  'Herbal Teas & Drinks': {
    icon: '🍵',
    subcategories: {
      'Lactation Teas': [
        { name: 'Fennel Tea (Saunf)', basePrice: 600, description: 'Organic fennel tea for milk production and digestion', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Fenugreek Tea (Methi)', basePrice: 650, description: 'Fenugreek tea to boost milk supply naturally', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Mother\'s Milk Tea Blend', basePrice: 850, description: 'Herbal blend with fenugreek, fennel, blessed thistle for lactation', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Jeera Water Mix', basePrice: 450, description: 'Cumin water powder for lactation and digestion', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Ajwain Tea', basePrice: 500, description: 'Carom seed tea for gas relief and milk production', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Shatavari Tea', basePrice: 950, description: 'Women wellness tea for hormones and lactation', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
      ],
      'Wellness Teas': [
        { name: 'Turmeric Latte Mix (Golden Milk)', basePrice: 800, description: 'Golden milk powder with turmeric, black pepper, and warming spices', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Ginger Tea (Adrak)', basePrice: 550, description: 'Organic ginger tea for immunity and warmth', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Tulsi Tea (Holy Basil)', basePrice: 650, description: 'Sacred basil tea for immunity and stress relief', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Chamomile Tea', basePrice: 700, description: 'Calming chamomile for sleep and relaxation', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Green Tea (Organic)', basePrice: 850, description: 'Antioxidant-rich green tea', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Moringa Tea', basePrice: 750, description: 'Superfood tea for energy and nutrients', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
        { name: 'Ashwagandha Tea', basePrice: 900, description: 'Adaptogenic tea for stress and energy', image: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=800' },
      ],
    }
  },
  'Organic Skincare': {
    icon: '✨',
    subcategories: {
      'Mother\'s Care': [
        { name: 'Nipple Balm (Organic)', basePrice: 850, description: 'Natural lanolin-free balm with coconut oil and shea butter for sore nipples', image: 'https://images.unsplash.com/photo-1556228852-80eb8a0547e0?w=800' },
        { name: 'Lanolin Cream (Pure)', basePrice: 950, description: 'Medical-grade lanolin for nursing mothers', image: 'https://images.unsplash.com/photo-1556228852-80eb8a0547e0?w=800' },
        { name: 'Stretch Mark Oil', basePrice: 1200, description: 'Organic oil blend to reduce stretch marks and scars', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
        { name: 'Perineal Healing Spray', basePrice: 950, description: 'Herbal spray with witch hazel for postpartum healing', image: 'https://images.unsplash.com/photo-1556228852-80eb8a0547e0?w=800' },
        { name: 'Belly Firming Cream', basePrice: 1400, description: 'Natural cream to tone postpartum belly', image: 'https://images.unsplash.com/photo-1556228852-80eb8a0547e0?w=800' },
        { name: 'Herbal Sitz Bath Soak', basePrice: 750, description: 'Healing herbs for postpartum sitz baths', image: 'https://images.unsplash.com/photo-1596755389378-c31d21fd1273?w=800' },
        { name: 'Nursing Pads (Organic Cotton)', basePrice: 600, description: 'Reusable organic cotton nursing pads', image: 'https://images.unsplash.com/photo-1515488042361-ee00e0ddd4e4?w=800' },
      ],
      'Face & Body': [
        { name: 'Kumkumadi Oil', basePrice: 1800, description: 'Ayurvedic face oil with saffron for glowing skin', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
        { name: 'Aloe Vera Gel (Organic)', basePrice: 700, description: 'Pure aloe gel for face and body', image: 'https://images.unsplash.com/photo-1596755389378-c31d21fd1273?w=800' },
        { name: 'Rose Water Face Mist', basePrice: 600, description: 'Hydrating rose water spray for face', image: 'https://images.unsplash.com/photo-1596755389378-c31d21fd1273?w=800' },
        { name: 'Shea Butter (Raw)', basePrice: 1100, description: 'Unrefined shea butter for deep moisturization', image: 'https://images.unsplash.com/photo-1556228852-80eb8a0547e0?w=800' },
        { name: 'Cocoa Butter (Organic)', basePrice: 950, description: 'Pure cocoa butter for skin elasticity', image: 'https://images.unsplash.com/photo-1556228852-80eb8a0547e0?w=800' },
        { name: 'Face Ubtan (Bridal)', basePrice: 800, description: 'Traditional face pack for glow', image: 'https://images.unsplash.com/photo-1599909903921-cd2d3a0b5dc1?w=800' },
        { name: 'Vitamin E Oil', basePrice: 850, description: 'Pure vitamin E for scars and skin', image: 'https://images.unsplash.com/photo-1608571423902-eed4a5ad8108?w=800' },
      ],
    }
  },
};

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

          if (batchCount >= MAX_BATCH_SIZE) {
            await batch.commit();
            console.log(`    ✅ Committed batch of ${batchCount} products`);
            batch = db.batch();
            batchCount = 0;
          }
        }
      }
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

  const categoriesData = Object.entries(productCategories).map(([name, data], index) => ({
    name,
    description: `Organic and traditional ${name.toLowerCase()}`,
    icon: data.icon,
    status: 'active',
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
