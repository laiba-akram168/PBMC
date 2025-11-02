import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:pbmc/constants/pbmc_theme.dart';

class BlogApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (context, child) {
        return MaterialApp(
          title: 'Mother & Baby Blog',
          theme: ThemeData(
            primarySwatch: Colors.purple,
            fontFamily: 'Montserrat',
          ),
          home: BlogDiscoverScreen(),
          routes: {
            '/blogList': (_) => BlogListScreen(),
            '/bookmarks': (_) => BookmarksScreen(),
          },
          onGenerateRoute: (settings) {
            if (settings.name == '/blogDetail') {
              final post = settings.arguments as BlogPost;
              return MaterialPageRoute(
                builder: (_) => BlogDetailScreen(post: post),
              );
            }
            return null;
          },
        );
      },
    );
  }
}

class BlogRepo {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser!.uid;

  Future<void> toggleBookmark(String postId, bool nowBookmarked) async {
    final ref = _db
        .collection('users')
        .doc(_uid)
        .collection('bookmarks')
        .doc(postId);
    if (nowBookmarked) {
      await ref.set({'createdAt': FieldValue.serverTimestamp()});
    } else {
      await ref.delete();
    }
  }

  Stream<Set<String>> bookmarksStream() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('bookmarks')
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toSet());
  }

  Future<void> updateProgress(String postId, double percent) async {
    final ref = _db
        .collection('users')
        .doc(_uid)
        .collection('progress')
        .doc(postId);
    await ref.set({
      'percent': percent.clamp(0, 1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<Map<String, double>> progressStream() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('progress')
        .snapshots()
        .map(
          (snap) => {
            for (final d in snap.docs)
              d.id: (d.data()['percent'] as num).toDouble(),
          },
        );
  }
}

final List<BlogPost> kAllPosts = [
  BlogPost(
    id: '5',
    title: 'Low-Mood After Birth vs. Postpartum Depression',
    summary:
        'The difference between “baby blues” and PPD, symptoms to watch for, and how to ask for help.',
    author: 'Dr. Maria Qureshi (Psychologist)',
    date: DateTime.now().subtract(const Duration(days: 1)),
    category: 'Mental Health',
    readTime: '7 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Baby blues: peaks day 3–5; usually resolves within two weeks.',
      'PPD: persistent low mood, loss of interest, sleep/appetite changes.',
      'Help works—therapy, support, and sometimes medication.',
    ],
    expertTip:
        'If symptoms last beyond two weeks or include self-harm thoughts, seek professional care immediately.',
    body:
        'Mood shifts are common after birth due to hormones, sleep loss, and new routines.\n\n'
        'Baby blues often resolve quickly, but PPD is more intense and longer lasting, affecting daily life and bonding.\n\n'
        'Talk to your partner, a trusted friend, or your doctor; early support improves outcomes.',
  ),
  BlogPost(
    id: '6',
    title: 'Breastfeeding 101: Latch, Supply, and Pain',
    summary:
        'How to achieve a deep latch, protect nipples, and understand milk supply signals.',
    author: 'Lactation Consultant Amina R.',
    date: DateTime.now().subtract(const Duration(days: 2)),
    category: 'Nutrition',
    readTime: '8 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Bring baby to breast, not breast to baby.',
      'Deep latch reduces nipple pain and damage.',
      'Supply follows demand—frequent, effective feeds matter.',
    ],
    expertTip:
        'Use breast compressions during feeds to keep milk flowing and baby engaged.',
    body:
        'A comfortable latch looks like more areola visible above the top lip than below, with wide mouth and flanged lips.\n\n'
        'If pain persists beyond initial seconds, break the latch gently and try again.\n\n'
        'Watch diapers and weight gain as objective signs that baby is getting enough.',
  ),
  BlogPost(
    id: '7',
    title: 'Bottle-Feeding, Paced Method',
    summary:
        'Reduce gas and overfeeding by pacing the flow and honoring baby’s cues.',
    author: 'Nurse Farah Imran',
    date: DateTime.now().subtract(const Duration(days: 3)),
    category: 'For Baby',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Hold the bottle more horizontal so baby works for the milk.',
      'Pause often to burp and check cues.',
      'Switch sides to mimic breast-feeding rhythm.',
    ],
    expertTip:
        'Use a slow-flow nipple and tilt the bottle just enough to fill the nipple, not gush.',
    body:
        'Paced feeding helps babies regulate intake, lowering spit-ups and discomfort.\n\n'
        'Take brief pauses during the feed to burp and reassess hunger cues.\n\n'
        'End the feed when baby turns away or loses interest—even if some milk remains.',
  ),
  BlogPost(
    id: '8',
    title: 'Postpartum Bleeding: What’s Normal?',
    summary:
        'Understanding lochia stages, warning signs, and when to call your doctor.',
    author: 'Dr. Sana Irfan (OB/GYN)',
    date: DateTime.now().subtract(const Duration(days: 4)),
    category: 'For Mother',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Lochia changes from red to pink/brown to yellow/white.',
      'Heavy bleeding with large clots needs evaluation.',
      'Rest and hydration support recovery.',
    ],
    expertTip:
        'Track pad changes; soaking a pad within an hour repeatedly requires urgent care.',
    body:
        'Lochia lasts several weeks and gradually lightens in color and amount.\n\n'
        'Watch for fever, foul odor, or sudden heavy flow which can indicate complications.\n\n'
        'Pace your activity; overexertion can cause temporary increases in bleeding.',
  ),
  BlogPost(
    id: '9',
    title: 'Soothing a Fussy Newborn: The 5 S’s',
    summary:
        'Swaddle, side/stomach hold (for soothing only), shush, swing, and suck—used safely.',
    author: 'Dr. Kamran Siddiqui',
    date: DateTime.now().subtract(const Duration(days: 5)),
    category: 'For Baby',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Recreate womb-like sensations.',
      'Use rhythmic, small movements—never shake.',
      'Offer a clean pacifier if appropriate.',
    ],
    expertTip:
        'White noise at nap/bedtime can help; keep volume similar to a soft shower.',
    body:
        'The 5 S’s calm the nervous system by providing familiar sensory input.\n\n'
        'Always place baby on the back for sleep, even if side/stomach holding soothed them when awake.\n\n'
        'Combine soothing techniques and watch for overstimulation cues.',
  ),
  BlogPost(
    id: '10',
    title: 'Pelvic Floor Recovery After Birth',
    summary: 'Gentle activation, posture tips, and when to see a physio.',
    author: 'Physio Anum Tariq',
    date: DateTime.now().subtract(const Duration(days: 6)),
    category: 'For Mother',
    readTime: '7 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Start with breath-coordinated pelvic floor engagement.',
      'Avoid heavy lifting in early weeks.',
      'Leakage or heaviness warrants assessment.',
    ],
    expertTip:
        'Exhale as you lift or stand to protect the core and pelvic floor.',
    body:
        'Recovery starts with awareness: diaphragmatic breathing and light contractions.\n\n'
        'Posture and bowel habits matter—don’t strain; use a footstool in the bathroom.\n\n'
        'A women’s health physio can tailor exercises to your delivery and symptoms.',
  ),
  BlogPost(
    id: '11',
    title: 'When to Introduce Tummy Time',
    summary:
        'Start early in short, frequent bursts to build neck and core strength.',
    author: 'Pediatric PT Ayesha Khan',
    date: DateTime.now().subtract(const Duration(days: 7)),
    category: 'For Baby',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Begin day 1 with 1–2 minutes, several times daily.',
      'Use your chest/shoulder as an option.',
      'Increase gradually as tolerance grows.',
    ],
    expertTip:
        'Get down on the floor face-to-face; your presence boosts tolerance.',
    body:
        'Tummy time prevents flat spots and supports motor milestones.\n\n'
        'Short, frequent sessions work better than long battles.\n\n'
        'Stop if baby is very upset and try again later after rest or a feed.',
  ),
  BlogPost(
    id: '12',
    title: 'Hydration Hacks for Breastfeeding Parents',
    summary: 'Practical ways to drink more without forcing it.',
    author: 'Dietitian Hiba Shah',
    date: DateTime.now().subtract(const Duration(days: 8)),
    category: 'Nutrition',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Keep a bottle within reach of feeding spots.',
      'Flavor water with lemon or mint.',
      'Soups and fruit count toward fluids.',
    ],
    expertTip:
        'Sip every time the baby feeds—pairing habits makes it effortless.',
    body:
        'Hydration needs rise during lactation but vary by climate and activity.\n\n'
        'Use reminders or partner support to build consistency.\n\n'
        'Check urine color (pale straw is ideal) as a quick hydration gauge.',
  ),
  BlogPost(
    id: '13',
    title: 'Building a Sleep-Friendly Nursery',
    summary:
        'Safe sleep first, with simple environment tweaks for better naps.',
    author: 'Sleep Coach Zara J.',
    date: DateTime.now().subtract(const Duration(days: 9)),
    category: 'For Baby',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Dark, cool, quiet space supports sleep.',
      'Firm mattress, fitted sheet only.',
      'Avoid sleep positioners and loose bedding.',
    ],
    expertTip: 'Use blackout curtains and a consistent pre-sleep routine cue.',
    body:
        'A calm environment reduces overstimulation and helps babies wind down.\n\n'
        'Follow ABC of sleep: Alone, on their Back, in a Crib.\n\n'
        'Consider a fan for light air movement and white noise.',
  ),
  BlogPost(
    id: '14',
    title: 'Cesarean Scar Care: Do’s and Don’ts',
    summary:
        'Keep it clean, watch for infection, and ask about scar massage timing.',
    author: 'Dr. Ayesha Malik',
    date: DateTime.now().subtract(const Duration(days: 10)),
    category: 'For Mother',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Follow your surgeon’s wound care instructions.',
      'Watch for redness, heat, or discharge.',
      'Ask about massage only after full closure.',
    ],
    expertTip:
        'Wear high-waisted, breathable fabrics to avoid friction on the incision.',
    body:
        'Early on, focus on hygiene and dryness; avoid heavy creams until cleared.\n\n'
        'After healing, gentle scar mobilization may help flexibility and sensation.\n\n'
        'Persistent pain or numbness deserves a review with your provider.',
  ),
  BlogPost(
    id: '15',
    title: 'Partners: How to Support After Birth',
    summary: 'Concrete ways partners can help recovery, feeding, and bonding.',
    author: 'Family Therapist Omar L.',
    date: DateTime.now().subtract(const Duration(days: 11)),
    category: 'For Mother',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Take on night diaper changes and meal prep.',
      'Protect nap windows by handling visitors.',
      'Notice mood shifts and check in often.',
    ],
    expertTip:
        'Create a “support rota” on the fridge so help is visible and shared.',
    body:
        'Recovery is a team effort; practical tasks relieve mental load.\n\n'
        'Partners can do skin-to-skin, burp baby, and manage laundry.\n\n'
        'Regular check-ins prevent resentment and keep communication open.',
  ),
  BlogPost(
    id: '16',
    title: 'Burp Positions: Which Work Best?',
    summary: 'Shoulder, seated, and over-arm positions explained.',
    author: 'Nurse Hina Akbar',
    date: DateTime.now().subtract(const Duration(days: 12)),
    category: 'For Baby',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Try different holds—every baby is unique.',
      'Gentle pats or rubs; avoid hard slaps.',
      'If no burp in a minute, continue feed and retry.',
    ],
    expertTip: 'Keep a cloth handy; relax your own shoulders to calm baby.',
    body:
        'Gas relief improves comfort and reduces spit-ups.\n\n'
        'Alternate positions if baby seems uncomfortable or arching.\n\n'
        'Burp midway through bottles and after nursing sessions.',
  ),
  BlogPost(
    id: '17',
    title: 'Core Rehab After Vaginal Birth',
    summary: 'Reconnect with breath and deep core before crunches.',
    author: 'Physio Maha S.',
    date: DateTime.now().subtract(const Duration(days: 13)),
    category: 'For Mother',
    readTime: '7 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Start with diaphragmatic breathing + TVA activation.',
      'Avoid high-pressure moves early (e.g., planks).',
      'Progress gradually under guidance if possible.',
    ],
    expertTip:
        'Use exhale for effort—standing, lifting, or rolling out of bed.',
    body:
        'Deep core work supports posture, pelvic floor, and back comfort.\n\n'
        'Reconnect first; strength returns more safely afterward.\n\n'
        'If doming or pain occurs, regress and seek assessment.',
  ),
  BlogPost(
    id: '18',
    title: 'Nipple Care: Preventing Cracks',
    summary:
        'Correct latch, air-drying, and when to use lanolin or hydrogel pads.',
    author: 'Lactation Consultant Mariam K.',
    date: DateTime.now().subtract(const Duration(days: 14)),
    category: 'Nutrition',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Deep latch is the best prevention.',
      'Express a little milk to dab after feeds.',
      'Hydrogel pads can soothe between sessions.',
    ],
    expertTip:
        'If damage persists, check for tongue-tie or positioning issues.',
    body:
        'Soreness in the first days can be normal, but cracks signal latch problems.\n\n'
        'Vary positions to change pressure points.\n\n'
        'Seek help early to avoid worsening pain and supply issues.',
  ),
  BlogPost(
    id: '19',
    title: 'Pumping Basics: Flange Fit and Schedule',
    summary: 'Comfortable flange sizes and realistic pumping plans.',
    author: 'IBCLC Noor Fatima',
    date: DateTime.now().subtract(const Duration(days: 15)),
    category: 'Nutrition',
    readTime: '8 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Measure nipple diameter to choose flange size.',
      'Pumping shouldn’t hurt—adjust suction first.',
      'Consistency beats marathon sessions.',
    ],
    expertTip:
        'Warm compress and gentle massage before sessions improve let-down.',
    body:
        'A correct flange creates a gentle seal without pulling areola excessively.\n\n'
        'Build a routine you can keep: shorter, regular sessions yield results.\n\n'
        'Store milk safely; label by date and use oldest first.',
  ),
  BlogPost(
    id: '20',
    title: 'Safe Babywearing: Newborn Tips',
    summary: 'Airway safety, T.I.C.K.S. rules, and carrier choices.',
    author: 'Doula Rida Hashmi',
    date: DateTime.now().subtract(const Duration(days: 16)),
    category: 'For Baby',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Tight, In view, Close enough to kiss, Keep chin off chest, Supported back.',
      'Practice over a soft surface first.',
      'Check baby’s temperature often.',
    ],
    expertTip:
        'Use the mirror test: you should see baby’s face and clear airway at a glance.',
    body:
        'Babywearing supports bonding and frees hands for daily tasks.\n\n'
        'Follow manufacturer instructions and adjust for both caregivers.\n\n'
        'Avoid fabric covering the face; recheck after movement.',
  ),
  BlogPost(
    id: '21',
    title: 'Gas Relief Exercises for Babies',
    summary: 'Bicycle legs, tummy circles, and warm baths to ease discomfort.',
    author: 'Pediatric PT Ayesha Khan',
    date: DateTime.now().subtract(const Duration(days: 17)),
    category: 'For Baby',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Gentle movements only—no force.',
      'Try after a small feed or when calm.',
      'Stop if baby resists or cries intensely.',
    ],
    expertTip: 'A warm bath followed by tummy time can help gas move along.',
    body:
        'Simple, rhythmic leg motions can mobilize trapped gas.\n\n'
        'Clockwise tummy circles may soothe the digestive tract.\n\n'
        'If symptoms persist or worsen, consult your pediatrician.',
  ),
  BlogPost(
    id: '22',
    title: 'Early Signs of Mastitis',
    summary:
        'Breast pain, redness, fever—what to do at home and when to get antibiotics.',
    author: 'Dr. Sana Irfan (OB/GYN)',
    date: DateTime.now().subtract(const Duration(days: 18)),
    category: 'For Mother',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Rest, hydration, continued milk removal.',
      'Warmth before feeds, cool after.',
      'Seek care if fever or symptoms escalate.',
    ],
    expertTip:
        'Feed or pump frequently to clear the affected area; don’t abruptly stop.',
    body:
        'Mastitis often begins with a clogged duct and inflammation.\n\n'
        'Early measures can prevent full infection.\n\n'
        'If you develop high fever or worsening pain, contact your provider promptly.',
  ),
  BlogPost(
    id: '23',
    title: 'Newborn Bathing: How Often?',
    summary: 'Umbilical cord care, sponge baths, and gentle skincare.',
    author: 'Nurse Laiba R.',
    date: DateTime.now().subtract(const Duration(days: 19)),
    category: 'For Baby',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      '2–3 baths per week are enough for newborns.',
      'Keep baths short and warm, not hot.',
      'Use fragrance-free products.',
    ],
    expertTip: 'Prepare everything within reach before undressing baby.',
    body:
        'Overbathing can dry newborn skin; focus on face, neck, hands, diaper area daily.\n\n'
        'Until the cord falls off, stick to sponge baths.\n\n'
        'Pat dry and moisturize with a simple, hypoallergenic lotion.',
  ),
  BlogPost(
    id: '24',
    title: 'Returning to Exercise: Week 6 and Beyond',
    summary: 'Clearance, progression, and red flags to pause.',
    author: 'Coach Madiha Khan',
    date: DateTime.now().subtract(const Duration(days: 20)),
    category: 'For Mother',
    readTime: '7 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Get clearance from your provider.',
      'Rebuild with low impact first.',
      'Watch for leaking, bulging, or pain.',
    ],
    expertTip:
        'Use a simple RPE (effort) scale; aim for 4–6/10 in early weeks.',
    body:
        'Walking, light resistance, and mobility are good starting points.\n\n'
        'Core and pelvic floor rehab underpin heavier training.\n\n'
        'If symptoms appear, back off and consult a women’s health physio.',
  ),
  BlogPost(
    id: '25',
    title: 'Vitamin D for Babies',
    summary: 'Supplement guidelines for breastfed and formula-fed infants.',
    author: 'Dr. Bilal Shah (Peds)',
    date: DateTime.now().subtract(const Duration(days: 21)),
    category: 'For Baby',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Breastfed infants often need supplementation.',
      'Use drop formulations as directed.',
      'Check local guidelines with your pediatrician.',
    ],
    expertTip:
        'Give drops directly into the mouth, not mixed in a full bottle that may not be finished.',
    body:
        'Vitamin D supports bone development and immunity.\n\n'
        'Dosages vary by region and pediatric guidance.\n\n'
        'If in doubt, ask your baby’s doctor for the current recommendation.',
  ),
  BlogPost(
    id: '26',
    title: 'Managing Visitors Kindly',
    summary: 'Boundaries, visiting hours, and protecting rest time.',
    author: 'Family Therapist Omar L.',
    date: DateTime.now().subtract(const Duration(days: 22)),
    category: 'For Mother',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Create a visiting window and stick to it.',
      'Ask visitors to bring food or do a chore.',
      'Limit holding if baby is overstimulated.',
    ],
    expertTip:
        'Post a friendly sign on the door with nap times and a hand-washing reminder.',
    body:
        'Supportive visitors are a gift—structure keeps them helpful.\n\n'
        'Protect feeding and nap slots to reduce stress.\n\n'
        'It’s okay to say “not today, we’re resting.”',
  ),
  BlogPost(
    id: '27',
    title: 'Colic vs. Normal Crying',
    summary: 'How to tell the difference and when to seek help.',
    author: 'Dr. Kamran Siddiqui',
    date: DateTime.now().subtract(const Duration(days: 23)),
    category: 'For Baby',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Colic meets the “rule of threes.”',
      'Check hunger, diaper, temperature, and comfort first.',
      'Persistent, inconsolable crying deserves evaluation.',
    ],
    expertTip: 'Keep a crying diary to spot patterns and triggers.',
    body:
        'Crying peaks around 6–8 weeks and then improves.\n\n'
        'If the cry is high-pitched or baby seems unwell, call your pediatrician.\n\n'
        'Soothing strategies plus parent breaks help everyone cope.',
  ),
  BlogPost(
    id: '28',
    title: 'The First Week Home: What Actually Helps',
    summary: 'Simple meals, a tidy feeding station, and realistic goals.',
    author: 'Doula Rida Hashmi',
    date: DateTime.now().subtract(const Duration(days: 24)),
    category: 'For Mother',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Batch snacks you can eat one-handed.',
      'Set up diaper + feeding caddies on each floor.',
      'One “must-do” per day keeps pressure low.',
    ],
    expertTip: 'Put a phone charger and water bottle at every nursing spot.',
    body:
        'The first week is an adjustment—keep routines light and flexible.\n\n'
        'Visitors can rotate chores; make a list they can pick from.\n\n'
        'Prioritize sleep and bonding over house perfection.',
  ),
  BlogPost(
    id: '29',
    title: 'Swaddling: Safety and Timing',
    summary: 'How to swaddle correctly and when to stop.',
    author: 'Nurse Laiba R.',
    date: DateTime.now().subtract(const Duration(days: 25)),
    category: 'For Baby',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Hip-friendly, snug at chest but loose at hips.',
      'Stop when rolling attempts begin.',
      'Always place baby on back to sleep.',
    ],
    expertTip:
        'Try a transitional sleep sack when it’s time to wean the swaddle.',
    body:
        'Swaddling soothes startle reflex but must allow hip movement.\n\n'
        'As soon as baby shows roll attempts, discontinue.\n\n'
        'Monitor room temperature to avoid overheating.',
  ),
  BlogPost(
    id: '30',
    title: 'Iron-Rich Postpartum Meals',
    summary:
        'Lentils, leafy greens, and vitamin C pairings that boost absorption.',
    author: 'Dietitian Hiba Shah',
    date: DateTime.now().subtract(const Duration(days: 26)),
    category: 'Nutrition',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Pair iron with vitamin C (e.g., lemon over spinach).',
      'Cook in cast iron to add small amounts of iron.',
      'Tea/coffee can reduce absorption when taken with meals.',
    ],
    expertTip: 'Squeeze lemon on lentil soups or add bell peppers to omelets.',
    body:
        'Low iron contributes to fatigue; build meals around iron sources.\n\n'
        'Vegetarian options include beans, chickpeas, tofu, and greens.\n\n'
        'Time caffeine away from iron-rich meals to maximize benefit.',
  ),
  BlogPost(
    id: '31',
    title: 'Cluster Feeding: What It Is',
    summary: 'Evenings of frequent feeds are normal and temporary.',
    author: 'IBCLC Noor Fatima',
    date: DateTime.now().subtract(const Duration(days: 27)),
    category: 'Nutrition',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Common in the first weeks.',
      'Helps increase supply during growth spurts.',
      'Plan easy dinners and cozy setup.',
    ],
    expertTip:
        'Create a “cluster kit” with snacks, water, phone, and burp cloths.',
    body:
        'Babies often feed more in the evening to tank up for night.\n\n'
        'It can be tiring—tag team with your partner for morale.\n\n'
        'As supply and baby’s stomach grow, sessions will space out.',
  ),
  BlogPost(
    id: '32',
    title: 'Room Sharing vs. Co-Sleeping',
    summary: 'Safety guidance and practical sleep setups.',
    author: 'Dr. Bilal Shah (Peds)',
    date: DateTime.now().subtract(const Duration(days: 28)),
    category: 'For Baby',
    readTime: '7 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Room share for at least 6 months is recommended by many orgs.',
      'Avoid soft surfaces and gaps.',
      'Never fall asleep with baby on a couch or armchair.',
    ],
    expertTip: 'A bedside bassinet preserves proximity with safer boundaries.',
    body:
        'Room sharing reduces SIDS risk and supports feeding.\n\n'
        'Co-sleeping carries risks; understand safe sleep principles if chosen.\n\n'
        'Keep the sleep surface firm and free of pillows/blankets.',
  ),
  BlogPost(
    id: '33',
    title: 'Perineal Care After Vaginal Birth',
    summary: 'Hygiene tips, sitz baths, and reducing swelling.',
    author: 'Midwife Shazia I.',
    date: DateTime.now().subtract(const Duration(days: 29)),
    category: 'For Mother',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Use a peri bottle after bathroom trips.',
      'Cold packs reduce swelling in early days.',
      'Pat dry—don’t rub.',
    ],
    expertTip:
        'Add a little salt to warm sitz baths for comfort (if approved by your provider).',
    body:
        'Perineal tissues are tender; gentle hygiene supports healing.\n\n'
        'Sitz baths can improve blood flow and comfort.\n\n'
        'Seek care for severe pain, foul odor, or fever.',
  ),
  BlogPost(
    id: '34',
    title: 'Taming the Witching Hour',
    summary: 'Late-afternoon fussiness strategies that work.',
    author: 'Sleep Coach Zara J.',
    date: DateTime.now().subtract(const Duration(days: 30)),
    category: 'For Baby',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Earlier nap helps prevent overtiredness.',
      'Dim lights and lower stimulation.',
      'Wear baby while prepping dinner.',
    ],
    expertTip:
        'Prep dinner at noon and reheat to free arms for soothing later.',
    body:
        'Many babies become fussy around sunset as fatigue builds.\n\n'
        'A calm routine, white noise, and gentle motion can help.\n\n'
        'Remember this phase passes; reduce evening obligations.',
  ),
  BlogPost(
    id: '35',
    title: 'Sore Back from Feeding? Fix Your Setup',
    summary: 'Ergonomics for nursing and bottle-feeding parents.',
    author: 'Physio Anum Tariq',
    date: DateTime.now().subtract(const Duration(days: 31)),
    category: 'For Mother',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Bring baby up to you with pillows.',
      'Feet supported; shoulders relaxed.',
      'Switch sides and positions often.',
    ],
    expertTip: 'Set a gentle reminder to stand and stretch every other feed.',
    body:
        'Hours of feeding add up—good posture saves your back.\n\n'
        'Use cushions and arm support; keep water within reach.\n\n'
        'Short mobility breaks prevent stiffness and neck pain.',
  ),
  BlogPost(
    id: '36',
    title: 'Heat Rash in Babies',
    summary: 'Prickly heat identification and easy fixes.',
    author: 'Dr. Bilal Shah (Peds)',
    date: DateTime.now().subtract(const Duration(days: 32)),
    category: 'For Baby',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Tiny red bumps in skin folds or under clothes.',
      'Keep cool, dry; avoid heavy lotions.',
      'Usually clears in a few days.',
    ],
    expertTip:
        'Dress baby in breathable cotton layers; skip plastic-backed pads.',
    body:
        'Overheating or humidity can trigger heat rash.\n\n'
        'Cool baths and airy clothing help the skin recover.\n\n'
        'See a doctor if rash looks infected or baby has fever.',
  ),
  BlogPost(
    id: '37',
    title: 'Caffeine and Breastfeeding',
    summary: 'How much is okay and how to spot sensitivity.',
    author: 'Dietitian Hiba Shah',
    date: DateTime.now().subtract(const Duration(days: 33)),
    category: 'Nutrition',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Moderation is generally fine for most.',
      'Watch baby for jitteriness or poor sleep.',
      'Time caffeine after a feed if sensitive.',
    ],
    expertTip: 'Switch to half-caf or tea if baby seems wired.',
    body:
        'A small portion of caffeine passes into breastmilk.\n\n'
        'Most babies tolerate moderate intake well.\n\n'
        'Adjust timing or amount based on your baby’s response.',
  ),
  BlogPost(
    id: '38',
    title: 'Diaper Rashes: Prevention and Treatment',
    summary: 'Barrier creams, frequent changes, and airing out.',
    author: 'Nurse Farah Imran',
    date: DateTime.now().subtract(const Duration(days: 34)),
    category: 'For Baby',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Change promptly and clean gently.',
      'Use zinc-oxide barrier when irritated.',
      'Let skin breathe daily.',
    ],
    expertTip: 'Pat dry; moisture trapped under wipes can worsen irritation.',
    body:
        'Most rashes resolve with good hygiene and barriers.\n\n'
        'If rash is severe or pimply, check for yeast and see your pediatrician.\n\n'
        'Avoid perfumed products that can sting.',
  ),
  BlogPost(
    id: '39',
    title: 'Safe Baby Bottles and Sterilizing',
    summary: 'Cleaning routines that are effective without overdoing it.',
    author: 'Nurse Hina Akbar',
    date: DateTime.now().subtract(const Duration(days: 35)),
    category: 'For Baby',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Wash thoroughly after each use.',
      'Sterilize regularly in early months.',
      'Air-dry on a clean rack.',
    ],
    expertTip: 'Use a dedicated bottle brush and replace when bristles fray.',
    body:
        'Consistent cleaning lowers infection risk.\n\n'
        'Follow manufacturer instructions for heat methods.\n\n'
        'Check nipples for cracks and replace as needed.',
  ),
  BlogPost(
    id: '40',
    title: 'Milk Storage: Fridge, Freezer, and Thawing',
    summary: 'Simple rules to keep expressed milk safe.',
    author: 'IBCLC Noor Fatima',
    date: DateTime.now().subtract(const Duration(days: 36)),
    category: 'Nutrition',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Label by date and time.',
      'Thaw in fridge or cool water, not at room temp.',
      'Never refreeze thawed milk.',
    ],
    expertTip:
        'Store in small portions (60–90 ml) to reduce waste after warming.',
    body:
        'Safe storage preserves nutrients and reduces bacterial growth.\n\n'
        'Use oldest milk first and discard leftovers after a feed.\n\n'
        'Check your local guidelines for specific time windows.',
  ),
  BlogPost(
    id: '41',
    title: 'Signs Baby Is Getting Enough Milk',
    summary: 'Diaper counts, weight trends, and satisfied cues.',
    author: 'Lactation Consultant Amina R.',
    date: DateTime.now().subtract(const Duration(days: 37)),
    category: 'Nutrition',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      '6+ wet diapers daily after day 5.',
      'Steady weight gain per pediatric chart.',
      'Content after most feeds.',
    ],
    expertTip: 'A weighted feed with an IBCLC can give objective reassurance.',
    body:
        'Diapers and growth are the clearest signals of adequate intake.\n\n'
        'Short feeds can still be effective with good transfer.\n\n'
        'If unsure, seek a lactation checkup early.',
  ),
  BlogPost(
    id: '42',
    title: 'Weaning: First Solids at ~6 Months',
    summary: 'Signs of readiness and first-week menu ideas.',
    author: 'Dietitian Hiba Shah',
    date: DateTime.now().subtract(const Duration(days: 38)),
    category: 'Nutrition',
    readTime: '7 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Sit with minimal support, good head control.',
      'Loss of tongue-thrust reflex.',
      'Interest in food and ability to grasp.',
    ],
    expertTip:
        'Offer iron-rich foods first (meat, lentils, fortified cereals).',
    body:
        'Start slow with single-ingredient foods and watch for reactions.\n\n'
        'Textures progress from smooth to mashed to soft finger foods.\n\n'
        'Milk remains the main nutrition source early in weaning.',
  ),
  BlogPost(
    id: '43',
    title: 'Diastasis Recti: What You Need to Know',
    summary: 'Ab separation basics and safe exercises.',
    author: 'Physio Maha S.',
    date: DateTime.now().subtract(const Duration(days: 39)),
    category: 'For Mother',
    readTime: '8 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Many separations improve with time and rehab.',
      'Avoid high-pressure moves initially.',
      'Focus on breath, TVA, and posture.',
    ],
    expertTip:
        'Check doming: if it appears, regress the exercise and retry with breath control.',
    body:
        'Diastasis is common and not a reason to avoid movement.\n\n'
        'Targeted rehab can restore function and aesthetics.\n\n'
        'Persistent bulging or pain warrants professional guidance.',
  ),
  BlogPost(
    id: '44',
    title: 'Baby Poop Colors: What’s Normal',
    summary: 'From meconium to mustard to green—when to call the doc.',
    author: 'Dr. Bilal Shah (Peds)',
    date: DateTime.now().subtract(const Duration(days: 40)),
    category: 'For Baby',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Mustard yellow/seedy is typical for breastfed babies.',
      'Green can be normal; watch overall symptoms.',
      'White or red needs immediate evaluation.',
    ],
    expertTip: 'Track changes along with feeding patterns to spot trends.',
    body:
        'Poop evolves quickly in the first weeks.\n\n'
        'Color alone rarely indicates trouble—behavior and feeding matter too.\n\n'
        'Call your pediatrician for concerning colors or dehydration signs.',
  ),
  BlogPost(
    id: '45',
    title: 'Postpartum Hair Loss',
    summary: 'Why it happens and how to care for scalp and strands.',
    author: 'Dermatologist Dr. Nida F.',
    date: DateTime.now().subtract(const Duration(days: 41)),
    category: 'For Mother',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Shedding peaks around 3–4 months postpartum.',
      'Choose gentle styling; avoid tight hairstyles.',
      'Nutrition and stress management help.',
    ],
    expertTip:
        'Use a wide-tooth comb and minimize heat styling during peak shedding.',
    body:
        'Hormonal shifts release hair from prolonged growth phase.\n\n'
        'Most regrowth occurs naturally over months.\n\n'
        'See a derm if you notice bald patches or scalp issues.',
  ),
  BlogPost(
    id: '46',
    title: 'The Power of Skin-to-Skin',
    summary: 'Benefits for temperature, bonding, and breastfeeding.',
    author: 'Doula Rida Hashmi',
    date: DateTime.now().subtract(const Duration(days: 42)),
    category: 'For Baby',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Stabilizes temperature and heart rate.',
      'Boosts parent confidence and milk let-down.',
      'Great for partners too.',
    ],
    expertTip: 'Use a blanket over both of you to keep warm and cozy.',
    body:
        'Start in the first hour and continue daily if possible.\n\n'
        'It’s calming for babies and grounding for parents.\n\n'
        'Skin-to-skin is helpful even after NICU discharges.',
  ),
  BlogPost(
    id: '47',
    title: 'Night Feeds Without Fully Waking',
    summary:
        'Prep, low lights, and quiet routines that help everyone back to sleep.',
    author: 'Sleep Coach Zara J.',
    date: DateTime.now().subtract(const Duration(days: 43)),
    category: 'For Baby',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Use dim red/orange light at night.',
      'Prep diapers and burp cloths beforehand.',
      'Keep interactions calm and brief.',
    ],
    expertTip:
        'Playlists of soft, repetitive sounds can cue quicker returns to sleep.',
    body:
        'Night feeds are easier when everything is within reach.\n\n'
        'Avoid bright screens that reset your body clock.\n\n'
        'Consistent cues teach baby the difference between day and night.',
  ),
  BlogPost(
    id: '48',
    title: 'Postpartum Anxiety: Not Just Worry',
    summary: 'Racing thoughts, physical symptoms, and where to get help.',
    author: 'Dr. Maria Qureshi (Psychologist)',
    date: DateTime.now().subtract(const Duration(days: 44)),
    category: 'Mental Health',
    readTime: '7 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Includes restlessness, chest tightness, intrusive thoughts.',
      'Sleep and nutrition can modulate symptoms.',
      'Therapy and peer support reduce isolation.',
    ],
    expertTip:
        'Try a 3-minute grounding drill: 5 things you see, 4 you feel, 3 you hear...',
    body:
        'Anxiety can spike postpartum due to responsibility and sleep loss.\n\n'
        'Coping plans and practical help reduce load.\n\n'
        'If worries are constant and impairing, reach out for care.',
  ),
  BlogPost(
    id: '49',
    title: 'Stool Softening Foods for Recovery',
    summary: 'Fiber and fluids that keep things moving post-delivery.',
    author: 'Dietitian Hiba Shah',
    date: DateTime.now().subtract(const Duration(days: 45)),
    category: 'Nutrition',
    readTime: '4 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Prunes, pears, oats, and chia help.',
      'Warm liquids stimulate bowel reflex.',
      'Gentle walks support motility.',
    ],
    expertTip: 'Keep a warm mug after breakfast to kickstart digestion.',
    body:
        'Constipation is common after birth and surgery.\n\n'
        'Combine fiber with water for best effect.\n\n'
        'Talk to your provider about safe stool softeners if needed.',
  ),
  BlogPost(
    id: '50',
    title: 'Newborn Cues: Hunger vs. Sleepy',
    summary: 'Early feeding cues and how to avoid overtiredness.',
    author: 'Nurse Laiba R.',
    date: DateTime.now().subtract(const Duration(days: 46)),
    category: 'For Baby',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Rooting, hand-to-mouth = hunger.',
      'Glazed stare, slower moves = sleepy.',
      'Respond early to keep baby calm.',
    ],
    expertTip:
        'Take a short pause: diaper, swaddle, and then feed if cues persist.',
    body:
        'Reading cues reduces crying and makes feeds smoother.\n\n'
        'Overtired babies feed poorly and sleep worse.\n\n'
        'A consistent flow—feed, play, sleep—can help some families.',
  ),
  BlogPost(
    id: '51',
    title: 'Car Seat Safety: First Ride Home',
    summary: 'Angle, harness fit, and winter clothing tips.',
    author: 'Safety Tech Rehan P.',
    date: DateTime.now().subtract(const Duration(days: 47)),
    category: 'For Baby',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Chest clip at armpit level.',
      'No bulky coats under straps.',
      'Rear-facing as long as possible.',
    ],
    expertTip:
        'Do the pinch test: straps snug so you can’t pinch webbing at the shoulder.',
    body:
        'Install base tightly with minimal seat movement.\n\n'
        'Use rolled towels per manual to achieve correct recline angle.\n\n'
        'Register your seat to receive recall notices.',
  ),
  BlogPost(
    id: '52',
    title: 'Milk Blisters (Bleb): What to Do',
    summary: 'Warmth, epsom soaks, and latch review.',
    author: 'IBCLC Noor Fatima',
    date: DateTime.now().subtract(const Duration(days: 48)),
    category: 'Nutrition',
    readTime: '5 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Often linked to friction or blocked pores.',
      'Warm soaks before feeds may help.',
      'Avoid self-lancing; seek guidance.',
    ],
    expertTip:
        'Olive oil on the nipple between feeds can keep the pore pliable.',
    body:
        'Blebs are painful white spots on the nipple surface.\n\n'
        'Address the cause—shallow latch, pump friction, or pressure.\n\n'
        'If recurrent, consult a lactation professional.',
  ),
  BlogPost(
    id: '53',
    title: 'Baby’s First Milestones: 0–3 Months',
    summary: 'What to expect and when to encourage play.',
    author: 'Pediatric PT Ayesha Khan',
    date: DateTime.now().subtract(const Duration(days: 49)),
    category: 'For Baby',
    readTime: '6 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Focus on tummy time and tracking.',
      'Smiles and coos are social wins.',
      'Every baby has their pace.',
    ],
    expertTip: 'Narrate your day—language input starts from birth.',
    body:
        'Milestones are ranges, not deadlines.\n\n'
        'Offer age-appropriate play for short bursts.\n\n'
        'Discuss concerns with your pediatrician early.',
  ),
  BlogPost(
    id: '54',
    title: 'When Should I Call the Doctor?',
    summary: 'Red flags for both parent and baby in the first month.',
    author: 'Dr. Sana Irfan (OB/GYN)',
    date: DateTime.now().subtract(const Duration(days: 50)),
    category: 'For Mother',
    readTime: '7 min',
    isBookmarked: false,
    progress: 0.0,
    keyPoints: const [
      'Fever, heavy bleeding, severe headache = urgent.',
      'For baby: poor feeding, lethargy, fever.',
      'Trust your instincts.',
    ],
    expertTip:
        'Keep a one-page “when to call” list on the fridge for quick reference.',
    body:
        'Clear guidance reduces anxiety and delays.\n\n'
        'Err on the side of caution—clinics expect newborn questions.\n\n'
        'If something feels off, it’s worth a call.',
  ),
];
BlogPost? _byId(String id) {
  try {
    return kAllPosts.firstWhere((p) => p.id == id);
  } catch (_) {
    return null;
  }
}

class BlogDiscoverScreen extends StatefulWidget {
  @override
  State<BlogDiscoverScreen> createState() => _BlogDiscoverScreenState();
}

class _BlogDiscoverScreenState extends State<BlogDiscoverScreen> {
  late final List<BlogPost> featuredPosts = [
    _byId('6'),
    _byId('32'),
    _byId('24'),
    _byId('42'),
  ].whereType<BlogPost>().toList();

  final List<String> categories = const [
    'All',
    'For Mother',
    'For Baby',
    'Nutrition',
    'Mental Health',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            color: PBMCTheme.textPrimary,
            size: 20.sp,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Mother & Baby Blog',
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.bookmark_border, color: PBMCTheme.primaryLight),
            onPressed: () => Navigator.pushNamed(context, '/bookmarks'),
          ),
        ],
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        withSafeArea: false,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 16.h),
                _buildHeader(),
                SizedBox(height: 24.h),
                _buildSectionTitle('Continue Reading', Icons.auto_stories),
                SizedBox(height: 12.h),
                featuredPosts.where((p) => p.progress > 0).isNotEmpty
                    ? _buildContinueReading()
                    : _buildEmptyState(
                        'No recent readings',
                        Icons.menu_book_outlined,
                      ),
                SizedBox(height: 32.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionTitle('Featured Articles', Icons.star_rounded),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/blogList'),
                      child: Text(
                        'See all',
                        style: TextStyle(
                          color: PBMCTheme.secondaryLight,
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                _buildFeaturedPosts(),
                SizedBox(height: 32.h),
                _buildSectionTitle('Browse Categories', Icons.category_rounded),
                SizedBox(height: 16.h),
                _buildCategories(),
                SizedBox(height: 24.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 800),
      tween: Tween<double>(begin: 0, end: 1),
      builder: (context, double value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                gradient: PBMCTheme.cardGradient,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: PBMCTheme.primaryLight.withOpacity(0.2),
                ),
                boxShadow: [
                  BoxShadow(
                    color: PBMCTheme.primaryColor.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      gradient: PBMCTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      Icons.local_library_rounded,
                      color: PBMCTheme.textPrimary,
                      size: 28.sp,
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Discover & Learn',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Expert tips for mothers & babies',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: PBMCTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: PBMCTheme.primaryLight, size: 22.sp),
        SizedBox(width: 8.w),
        Text(
          title,
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: PBMCTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            PBMCTheme.cardColor.withOpacity(0.3),
            PBMCTheme.cardColor.withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: PBMCTheme.dividerColor.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: PBMCTheme.textSecondary, size: 32.sp),
          SizedBox(width: 16.w),
          Text(
            message,
            style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 14.sp),
          ),
        ],
      ),
    );
  }

  Widget _buildCategories() {
    return Wrap(
      spacing: 10.w,
      runSpacing: 10.h,
      children: categories.asMap().entries.map((entry) {
        final index = entry.key;
        final category = entry.value;
        return TweenAnimationBuilder(
          duration: Duration(milliseconds: 300 + (index * 100)),
          tween: Tween<double>(begin: 0, end: 1),
          builder: (context, double value, child) {
            return Transform.scale(
              scale: value,
              child: GestureDetector(
                onTap: () => _navigateToCategory(category),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        PBMCTheme.primaryColor.withOpacity(0.6),
                        PBMCTheme.primaryDark.withOpacity(0.6),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: PBMCTheme.primaryLight.withOpacity(0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: PBMCTheme.primaryColor.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getCategoryIcon(category),
                        color: PBMCTheme.textPrimary,
                        size: 16.sp,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        category,
                        style: TextStyle(
                          color: PBMCTheme.textPrimary,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }).toList(),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'For Mother':
        return Icons.pregnant_woman_rounded;
      case 'For Baby':
        return Icons.child_care_rounded;
      case 'Nutrition':
        return Icons.restaurant_rounded;
      case 'Mental Health':
        return Icons.psychology_rounded;
      default:
        return Icons.grid_view_rounded;
    }
  }

  Widget _buildContinueReading() {
    final posts = featuredPosts.where((post) => post.progress > 0).toList();
    return SizedBox(
      height: 140.h,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = posts[index];
          return TweenAnimationBuilder(
            duration: Duration(milliseconds: 300 + (index * 100)),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, double value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(50 * (1 - value), 0),
                  child: GestureDetector(
                    onTap: () => _navigateToBlogDetail(post),
                    child: Container(
                      width: 240.w,
                      margin: EdgeInsets.only(right: 12.w),
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        gradient: PBMCTheme.cardGradient,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(
                          color: PBMCTheme.primaryLight.withOpacity(0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: PBMCTheme.primaryColor.withOpacity(0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(6.w),
                                decoration: BoxDecoration(
                                  color: PBMCTheme.primaryColor.withOpacity(
                                    0.3,
                                  ),
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                                child: Icon(
                                  Icons.book_rounded,
                                  color: PBMCTheme.primaryLight,
                                  size: 16.sp,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  post.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.sp,
                                    color: PBMCTheme.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8.r),
                            child: LinearProgressIndicator(
                              value: post.progress.clamp(0.0, 1.0),
                              backgroundColor: PBMCTheme.dividerColor
                                  .withOpacity(0.3),
                              color: PBMCTheme.primaryLight,
                              minHeight: 6.h,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${(post.progress * 100).round()}% completed',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: PBMCTheme.textSecondary,
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios,
                                size: 12.sp,
                                color: PBMCTheme.primaryLight,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFeaturedPosts() {
    return Column(
      children: featuredPosts
          .map(
            (post) => BlogPostCard(
              post: post,
              onTap: () => _navigateToBlogDetail(post),
              onBookmark: () => _toggleBookmark(post.id),
            ),
          )
          .toList(),
    );
  }

  void _toggleBookmark(String postId) {
    setState(() {
      final idx = featuredPosts.indexWhere((p) => p.id == postId);
      if (idx != -1)
        featuredPosts[idx].isBookmarked = !featuredPosts[idx].isBookmarked;
    });
  }

  void _navigateToBlogDetail(BlogPost post) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BlogDetailScreen(post: post)),
    );
  }

  void _navigateToCategory(String category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlogListScreen(initialCategory: category),
      ),
    );
  }
}

class BlogListScreen extends StatefulWidget {
  final String? initialCategory;
  BlogListScreen({this.initialCategory});

  @override
  State<BlogListScreen> createState() => _BlogListScreenState();
}

class _BlogListScreenState extends State<BlogListScreen> {
  String _selectedCategory = 'All';
  String _sortBy = 'Newest';
  bool _isLoading = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory ?? 'All';
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      await Future.delayed(const Duration(milliseconds: 400));
      setState(() => _isLoading = false);
    } catch (_) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // ALWAYS read from the global list:
    final source = kAllPosts;

    final filtered = _selectedCategory == 'All'
        ? source
        : source.where((p) => p.category == _selectedCategory).toList();

    final sorted = [...filtered]
      ..sort((a, b) {
        switch (_sortBy) {
          case 'Newest':
            return b.date.compareTo(a.date);
          case 'Popular':
            return (b.isBookmarked ? 1 : 0).compareTo(a.isBookmarked ? 1 : 0);
          case 'Recently Updated':
            return b.date.compareTo(a.date);
          default:
            return b.date.compareTo(a.date);
        }
      });

    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            color: PBMCTheme.textPrimary,
            size: 20.sp,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Blog Articles',
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: PBMCTheme.primaryLight),
            onPressed: _showSearchDialog,
          ),
          IconButton(
            icon: Icon(Icons.filter_list, color: PBMCTheme.primaryLight),
            onPressed: _showFilters,
          ),
        ],
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        withSafeArea: false,
        child: SafeArea(child: _buildContent(sorted)),
      ),
    );
  }

  Widget _buildContent(List<BlogPost> posts) {
    if (_isLoading) return _buildSkeletonLoader();
    if (_hasError) return _buildErrorState();
    if (posts.isEmpty) return _buildEmptyState();

    return RefreshIndicator(
      onRefresh: _loadPosts,
      child: ListView.builder(
        padding: EdgeInsets.all(16.w),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          return BlogPostCard(
            post: posts[index],
            onTap: () => _navigateToDetail(posts[index]),
            onBookmark: () => setState(() {
              posts[index].isBookmarked = !posts[index].isBookmarked;
            }),
          );
        },
      ),
    );
  }

  Widget _buildSkeletonLoader() {
    return ListView.builder(
      padding: EdgeInsets.all(16.w),
      itemCount: 5,
      itemBuilder: (context, index) => Container(
        margin: EdgeInsets.only(bottom: 16.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              PBMCTheme.cardColor.withOpacity(0.3),
              PBMCTheme.cardColor.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: PBMCTheme.dividerColor.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 16.h,
              width: 100.w,
              decoration: BoxDecoration(
                color: PBMCTheme.dividerColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            SizedBox(height: 12.h),
            Container(
              height: 20.h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: PBMCTheme.dividerColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              height: 14.h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: PBMCTheme.dividerColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  PBMCTheme.errorColor.withOpacity(0.2),
                  PBMCTheme.errorColor.withOpacity(0.1),
                ],
              ),
            ),
            child: Icon(
              Icons.error_outline,
              size: 48.sp,
              color: PBMCTheme.errorColor,
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            'Failed to load posts',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
              color: PBMCTheme.textPrimary,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Please try again',
            style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 14.sp),
          ),
          SizedBox(height: 24.h),
          ElevatedButton(
            onPressed: _loadPosts,
            style: ElevatedButton.styleFrom(
              backgroundColor: PBMCTheme.primaryColor,
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 12.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            child: Text(
              'Retry',
              style: TextStyle(color: PBMCTheme.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  PBMCTheme.primaryColor.withOpacity(0.2),
                  PBMCTheme.primaryColor.withOpacity(0.1),
                ],
              ),
            ),
            child: Icon(
              Icons.article_outlined,
              size: 48.sp,
              color: PBMCTheme.primaryLight,
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            'No articles found',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
              color: PBMCTheme.textPrimary,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Try adjusting your filters',
            style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 14.sp),
          ),
        ],
      ),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (context) {
        return AlertDialog(
          backgroundColor: PBMCTheme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
            side: BorderSide(color: PBMCTheme.primaryLight.withOpacity(0.2)),
          ),
          title: Text(
            'Search Articles',
            style: TextStyle(
              color: PBMCTheme.textPrimary,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: TextField(
            style: TextStyle(color: PBMCTheme.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search title, author...',
              hintStyle: TextStyle(color: PBMCTheme.textSecondary),
              filled: true,
              fillColor: PBMCTheme.scaffoldBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide(
                  color: PBMCTheme.primaryLight.withOpacity(0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide(
                  color: PBMCTheme.primaryLight.withOpacity(0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide(color: PBMCTheme.primaryLight),
              ),
              prefixIcon: Icon(Icons.search, color: PBMCTheme.primaryLight),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(color: PBMCTheme.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                // hook up local search if you want
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                'Search',
                style: TextStyle(color: PBMCTheme.textPrimary),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            gradient: PBMCTheme.cardGradient,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24.r),
              topRight: Radius.circular(24.r),
            ),
            border: Border.all(color: PBMCTheme.primaryLight.withOpacity(0.2)),
          ),
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.tune,
                          color: PBMCTheme.primaryLight,
                          size: 24.sp,
                        ),
                        SizedBox(width: 12.w),
                        Text(
                          'Filters',
                          style: TextStyle(
                            fontSize: 20.sp,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: PBMCTheme.textSecondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                SizedBox(height: 24.h),
                Text(
                  'Sort by',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: ['Newest', 'Popular', 'Recently Updated'].map((
                    option,
                  ) {
                    final isSelected = _sortBy == option;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _sortBy = option);
                        Navigator.pop(context);
                        _loadPosts();
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          gradient: isSelected
                              ? PBMCTheme.primaryGradient
                              : LinearGradient(
                                  colors: [
                                    PBMCTheme.scaffoldBackground,
                                    PBMCTheme.scaffoldBackground,
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: isSelected
                                ? PBMCTheme.primaryLight
                                : PBMCTheme.dividerColor.withOpacity(0.5),
                          ),
                        ),
                        child: Text(
                          option,
                          style: TextStyle(
                            color: isSelected
                                ? PBMCTheme.textPrimary
                                : PBMCTheme.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                SizedBox(height: 24.h),
                Text(
                  'Categories',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: PBMCTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children:
                      [
                        'All',
                        'For Mother',
                        'For Baby',
                        'Nutrition',
                        'Mental Health',
                      ].map((category) {
                        final isSelected = _selectedCategory == category;
                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedCategory = category);
                            Navigator.pop(context);
                            _loadPosts();
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 10.h,
                            ),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? PBMCTheme.primaryGradient
                                  : LinearGradient(
                                      colors: [
                                        PBMCTheme.scaffoldBackground,
                                        PBMCTheme.scaffoldBackground,
                                      ],
                                    ),
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: isSelected
                                    ? PBMCTheme.primaryLight
                                    : PBMCTheme.dividerColor.withOpacity(0.5),
                              ),
                            ),
                            child: Text(
                              category,
                              style: TextStyle(
                                color: isSelected
                                    ? PBMCTheme.textPrimary
                                    : PBMCTheme.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                ),
                SizedBox(height: 24.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _sortBy = 'Newest';
                          _selectedCategory = 'All';
                        });
                        Navigator.pop(context);
                        _loadPosts();
                      },
                      child: Text(
                        'Reset',
                        style: TextStyle(color: PBMCTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _navigateToDetail(BlogPost post) {
    // Either works:
    // Navigator.pushNamed(context, '/blogDetail', arguments: post);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BlogDetailScreen(post: post)),
    );
  }
}

class BlogDetailScreen extends StatefulWidget {
  final BlogPost post;
  BlogDetailScreen({required this.post});

  @override
  State<BlogDetailScreen> createState() => _BlogDetailScreenState();
}

class _BlogDetailScreenState extends State<BlogDetailScreen> {
  double _textScale = 1.0;
  double _readingProgress = 0.0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _readingProgress = widget.post.progress.clamp(0.0, 1.0);
    _scrollController.addListener(_updateReadingProgress);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateReadingProgress(),
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateReadingProgress);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateReadingProgress() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    final p = maxScroll <= 0
        ? 0.0
        : (currentScroll / maxScroll).clamp(0.0, 1.0);
    if (mounted) setState(() => _readingProgress = p);
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;

    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            color: PBMCTheme.textPrimary,
            size: 20.sp,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          post.category,
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.text_fields, color: PBMCTheme.primaryLight),
            onPressed: _showTextSizeOptions,
          ),
          IconButton(
            icon: Icon(
              post.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: post.isBookmarked
                  ? PBMCTheme.primaryLight
                  : PBMCTheme.textSecondary,
            ),
            onPressed: _toggleBookmark,
          ),
          IconButton(
            icon: Icon(Icons.share, color: PBMCTheme.primaryLight),
            onPressed: _shareArticle,
          ),
        ],
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        withSafeArea: false,
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Container(
                margin: EdgeInsets.only(top: 8.h),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: LinearProgressIndicator(
                    value: _readingProgress,
                    backgroundColor: PBMCTheme.dividerColor.withOpacity(0.3),
                    color: PBMCTheme.primaryLight,
                    minHeight: 3.h,
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TweenAnimationBuilder(
                      duration: const Duration(milliseconds: 600),
                      tween: Tween<double>(begin: 0, end: 1),
                      builder: (context, double value, child) {
                        return Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 20 * (1 - value)),
                            child: child,
                          ),
                        );
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              gradient: PBMCTheme.primaryGradient,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _getCategoryIcon(post.category),
                                  color: PBMCTheme.textPrimary,
                                  size: 14.sp,
                                ),
                                SizedBox(width: 6.w),
                                Text(
                                  post.category,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w600,
                                    color: PBMCTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 16.h),
                          Text(
                            post.title,
                            style: TextStyle(
                              fontSize: 26.sp * _textScale,
                              fontWeight: FontWeight.bold,
                              color: PBMCTheme.textPrimary,
                              height: 1.3,
                            ),
                          ),
                          SizedBox(height: 20.h),
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(2.w),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: PBMCTheme.primaryGradient,
                                ),
                                child: CircleAvatar(
                                  radius: 20.r,
                                  backgroundColor: PBMCTheme.cardColor,
                                  child: Text(
                                    (post.author.isNotEmpty
                                            ? post.author[0]
                                            : '?')
                                        .toUpperCase(),
                                    style: TextStyle(
                                      color: PBMCTheme.textPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      post.author.isEmpty
                                          ? 'Unknown author'
                                          : post.author,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: PBMCTheme.textPrimary,
                                        fontSize: 14.sp,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.access_time,
                                          size: 12.sp,
                                          color: PBMCTheme.textSecondary,
                                        ),
                                        SizedBox(width: 4.w),
                                        Text(
                                          '${post.readTime} • ${DateFormat('MMM d, yyyy').format(post.date)}',
                                          style: TextStyle(
                                            color: PBMCTheme.textSecondary,
                                            fontSize: 12.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 28.h),
                    Divider(
                      color: PBMCTheme.dividerColor.withOpacity(0.5),
                      thickness: 1,
                    ),
                    SizedBox(height: 20.h),
                    ..._buildBody(post.body),
                    SizedBox(height: 24.h),
                    if (post.keyPoints.isNotEmpty) ...[
                      Container(
                        padding: EdgeInsets.all(20.w),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              PBMCTheme.primaryColor.withOpacity(0.15),
                              PBMCTheme.primaryDark.withOpacity(0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(
                            color: PBMCTheme.primaryLight.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.lightbulb_outline_rounded,
                                  color: PBMCTheme.primaryLight,
                                  size: 24.sp,
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  'Key Points',
                                  style: TextStyle(
                                    fontSize: 20.sp * _textScale,
                                    fontWeight: FontWeight.bold,
                                    color: PBMCTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16.h),
                            ...post.keyPoints.map(
                              (kp) => Padding(
                                padding: EdgeInsets.only(bottom: 12.h),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      margin: EdgeInsets.only(
                                        top: 6.h,
                                        right: 12.w,
                                      ),
                                      width: 6.w,
                                      height: 6.w,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: PBMCTheme.primaryLight,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        kp,
                                        style: TextStyle(
                                          fontSize: 15.sp * _textScale,
                                          color: PBMCTheme.textPrimary,
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 24.h),
                    ],
                    if (post.expertTip.isNotEmpty)
                      Container(
                        padding: EdgeInsets.all(20.w),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              PBMCTheme.secondaryColor.withOpacity(0.2),
                              PBMCTheme.secondaryDark.withOpacity(0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(
                            color: PBMCTheme.secondaryLight.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.psychology_rounded,
                                  color: PBMCTheme.secondaryLight,
                                  size: 24.sp,
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  'Expert Tip',
                                  style: TextStyle(
                                    fontSize: 18.sp * _textScale,
                                    fontWeight: FontWeight.bold,
                                    color: PBMCTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12.h),
                            Text(
                              post.expertTip,
                              style: TextStyle(
                                fontSize: 15.sp * _textScale,
                                color: PBMCTheme.textPrimary,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    SizedBox(height: 32.h),
                    Row(
                      children: [
                        Icon(
                          Icons.article_outlined,
                          color: PBMCTheme.primaryLight,
                          size: 22.sp,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          'Related Articles',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            color: PBMCTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    _buildRelatedArticles(),
                    SizedBox(height: 24.h),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'For Mother':
        return Icons.pregnant_woman_rounded;
      case 'For Baby':
        return Icons.child_care_rounded;
      case 'Nutrition':
        return Icons.restaurant_rounded;
      case 'Mental Health':
        return Icons.psychology_rounded;
      default:
        return Icons.article_rounded;
    }
  }

  List<Widget> _buildBody(String body) {
    final paras = body
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return paras
        .map(
          (p) => Padding(
            padding: EdgeInsets.only(bottom: 16.h),
            child: Text(
              p,
              style: TextStyle(
                fontSize: 16.sp * _textScale,
                height: 1.7,
                color: PBMCTheme.textPrimary,
                letterSpacing: 0.2,
              ),
            ),
          ),
        )
        .toList();
  }

  Widget _buildRelatedArticles() {
    // simple: pick two with same category (different id)
    final sameCat = kAllPosts
        .where(
          (p) => p.category == widget.post.category && p.id != widget.post.id,
        )
        .take(2)
        .toList();

    return Column(
      children: sameCat
          .map(
            (post) => BlogPostCard(
              post: post,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => BlogDetailScreen(post: post)),
              ),
              onBookmark: () =>
                  setState(() => post.isBookmarked = !post.isBookmarked),
            ),
          )
          .toList(),
    );
  }

  void _showTextSizeOptions() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: PBMCTheme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
            side: BorderSide(color: PBMCTheme.primaryLight.withOpacity(0.2)),
          ),
          title: Row(
            children: [
              Icon(
                Icons.text_fields,
                color: PBMCTheme.primaryLight,
                size: 24.sp,
              ),
              SizedBox(width: 12.w),
              Text(
                'Text Size',
                style: TextStyle(
                  color: PBMCTheme.textPrimary,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: PBMCTheme.primaryLight,
                  inactiveTrackColor: PBMCTheme.dividerColor,
                  thumbColor: PBMCTheme.primaryColor,
                  overlayColor: PBMCTheme.primaryColor.withOpacity(0.2),
                ),
                child: Slider(
                  value: _textScale,
                  min: 0.8,
                  max: 1.5,
                  divisions: 7,
                  label: _textScale.toStringAsFixed(1),
                  onChanged: (v) {
                    setState(() => _textScale = v);
                    setDialogState(() => _textScale = v);
                  },
                ),
              ),
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: PBMCTheme.scaffoldBackground,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  'Current size: ${_textScale.toStringAsFixed(1)}x',
                  style: TextStyle(
                    color: PBMCTheme.textSecondary,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: PBMCTheme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                'Close',
                style: TextStyle(color: PBMCTheme.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleBookmark() {
    setState(() => widget.post.isBookmarked = !widget.post.isBookmarked);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              widget.post.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: PBMCTheme.textPrimary,
              size: 20.sp,
            ),
            SizedBox(width: 12.w),
            Text(
              widget.post.isBookmarked ? 'Article saved' : 'Article removed',
              style: TextStyle(color: PBMCTheme.textPrimary),
            ),
          ],
        ),
        backgroundColor: PBMCTheme.cardColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: BorderSide(color: PBMCTheme.primaryLight.withOpacity(0.3)),
        ),
      ),
    );
  }

  void _shareArticle() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.share, color: PBMCTheme.textPrimary, size: 20.sp),
            SizedBox(width: 12.w),
            Text(
              'Sharing article...',
              style: TextStyle(color: PBMCTheme.textPrimary),
            ),
          ],
        ),
        backgroundColor: PBMCTheme.cardColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: BorderSide(color: PBMCTheme.primaryLight.withOpacity(0.3)),
        ),
      ),
    );
  }
}

class BookmarksScreen extends StatefulWidget {
  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List<BlogPost> savedPosts = [
    if (_byId('6') != null)
      _byId('6')!.copyWith(isBookmarked: true, progress: 0.35),
  ];

  bool _isSelecting = false;
  Set<String> _selectedPosts = {};
  String _sortBy = 'date';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.scaffoldBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            color: PBMCTheme.textPrimary,
            size: 20.sp,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Saved Articles',
          style: TextStyle(
            color: PBMCTheme.textPrimary,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: _buildAppBarActions(),
      ),
      body: PBMCTheme.buildBackground(
        withDecorations: true,
        withSafeArea: false,
        child: SafeArea(child: _buildContent()),
      ),
    );
  }

  List<Widget> _buildAppBarActions() {
    if (_isSelecting) {
      return [
        IconButton(
          icon: Icon(Icons.delete, color: PBMCTheme.errorColor),
          onPressed: _deleteSelected,
        ),
        IconButton(
          icon: Icon(Icons.close, color: PBMCTheme.textSecondary),
          onPressed: _cancelSelection,
        ),
      ];
    } else {
      return [
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: PBMCTheme.primaryLight),
          color: PBMCTheme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
            side: BorderSide(color: PBMCTheme.primaryLight.withOpacity(0.2)),
          ),
          onSelected: (v) => setState(() => _sortBy = v),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'Recently Saved',
              child: Text(
                'Recently Saved',
                style: TextStyle(color: PBMCTheme.textPrimary),
              ),
            ),
            PopupMenuItem(
              value: 'Recently Updated',
              child: Text(
                'Recently Updated',
                style: TextStyle(color: PBMCTheme.textPrimary),
              ),
            ),
          ],
        ),
      ];
    }
  }

  Widget _buildContent() {
    if (savedPosts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    PBMCTheme.primaryColor.withOpacity(0.2),
                    PBMCTheme.primaryDark.withOpacity(0.1),
                  ],
                ),
              ),
              child: Icon(
                Icons.bookmark_border,
                size: 64.sp,
                color: PBMCTheme.primaryLight,
              ),
            ),
            SizedBox(height: 24.h),
            Text(
              'No saved articles',
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: PBMCTheme.textPrimary,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Save articles to read later',
              style: TextStyle(color: PBMCTheme.textSecondary, fontSize: 14.sp),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        if (_isSelecting)
          Container(
            margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  PBMCTheme.primaryColor.withOpacity(0.3),
                  PBMCTheme.primaryDark.withOpacity(0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: PBMCTheme.primaryLight.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: PBMCTheme.primaryLight,
                  size: 20.sp,
                ),
                SizedBox(width: 8.w),
                Text(
                  '${_selectedPosts.length} selected',
                  style: TextStyle(
                    color: PBMCTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _selectAll,
                  child: Text(
                    'Select all',
                    style: TextStyle(color: PBMCTheme.primaryLight),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(16.w),
            physics: const BouncingScrollPhysics(),
            itemCount: savedPosts.length,
            itemBuilder: (_, i) {
              final post = savedPosts[i];
              return BlogPostCard(
                post: post,
                onTap: () => _handlePostTap(post),
                onBookmark: () => _removeBookmark(post.id),
                isSelected: _isSelecting && _selectedPosts.contains(post.id),
              );
            },
          ),
        ),
      ],
    );
  }

  void _handlePostTap(BlogPost post) {
    if (_isSelecting) {
      setState(() {
        _selectedPosts.contains(post.id)
            ? _selectedPosts.remove(post.id)
            : _selectedPosts.add(post.id);
      });
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BlogDetailScreen(post: post)),
      );
    }
  }

  void _cancelSelection() {
    setState(() {
      _isSelecting = false;
      _selectedPosts.clear();
    });
  }

  void _selectAll() {
    setState(() => _selectedPosts = savedPosts.map((p) => p.id).toSet());
  }

  void _deleteSelected() {
    setState(() {
      savedPosts.removeWhere((p) => _selectedPosts.contains(p.id));
      _isSelecting = false;
      _selectedPosts.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.delete, color: PBMCTheme.errorColor, size: 20.sp),
            SizedBox(width: 12.w),
            Text(
              'Articles removed',
              style: TextStyle(color: PBMCTheme.textPrimary),
            ),
          ],
        ),
        backgroundColor: PBMCTheme.cardColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: BorderSide(color: PBMCTheme.primaryLight.withOpacity(0.3)),
        ),
      ),
    );
  }

  void _removeBookmark(String postId) {
    setState(() => savedPosts.removeWhere((p) => p.id == postId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.bookmark_border,
              color: PBMCTheme.textPrimary,
              size: 20.sp,
            ),
            SizedBox(width: 12.w),
            Text(
              'Article removed',
              style: TextStyle(color: PBMCTheme.textPrimary),
            ),
          ],
        ),
        backgroundColor: PBMCTheme.cardColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: BorderSide(color: PBMCTheme.primaryLight.withOpacity(0.3)),
        ),
      ),
    );
  }
}

class BlogPostCard extends StatefulWidget {
  final BlogPost post;
  final VoidCallback onTap;
  final VoidCallback onBookmark;
  final bool isSelected;

  const BlogPostCard({
    required this.post,
    required this.onTap,
    required this.onBookmark,
    this.isSelected = false,
  });

  @override
  State<BlogPostCard> createState() => _BlogPostCardState();
}

class _BlogPostCardState extends State<BlogPostCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'For Mother':
        return Icons.pregnant_woman_rounded;
      case 'For Baby':
        return Icons.child_care_rounded;
      case 'Nutrition':
        return Icons.restaurant_rounded;
      case 'Mental Health':
        return Icons.psychology_rounded;
      default:
        return Icons.article_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 300),
      tween: Tween<double>(begin: 0, end: 1),
      builder: (context, double value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: GestureDetector(
          onTapDown: (_) {
            setState(() => _isPressed = true);
            _controller.forward();
          },
          onTapUp: (_) {
            setState(() => _isPressed = false);
            _controller.reverse();
            widget.onTap();
          },
          onTapCancel: () {
            setState(() => _isPressed = false);
            _controller.reverse();
          },
          child: Container(
            margin: EdgeInsets.only(bottom: 16.h),
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              gradient: widget.isSelected
                  ? LinearGradient(
                      colors: [
                        PBMCTheme.primaryColor.withOpacity(0.3),
                        PBMCTheme.primaryDark.withOpacity(0.2),
                      ],
                    )
                  : PBMCTheme.cardGradient,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: widget.isSelected
                    ? PBMCTheme.primaryLight
                    : PBMCTheme.primaryLight.withOpacity(0.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: PBMCTheme.primaryColor.withOpacity(0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            PBMCTheme.primaryColor.withOpacity(0.6),
                            PBMCTheme.primaryDark.withOpacity(0.6),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getCategoryIcon(widget.post.category),
                            size: 12.sp,
                            color: PBMCTheme.textPrimary,
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            widget.post.category,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: PBMCTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.post.isBookmarked
                            ? PBMCTheme.primaryColor.withOpacity(0.2)
                            : Colors.transparent,
                      ),
                      child: IconButton(
                        icon: Icon(
                          widget.post.isBookmarked
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          color: widget.post.isBookmarked
                              ? PBMCTheme.primaryLight
                              : PBMCTheme.textSecondary,
                          size: 22.sp,
                        ),
                        onPressed: widget.onBookmark,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  widget.post.title,
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.bold,
                    color: PBMCTheme.textPrimary,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 8.h),
                Text(
                  widget.post.summary,
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: PBMCTheme.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(2.w),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            PBMCTheme.primaryColor.withOpacity(0.5),
                            PBMCTheme.primaryDark.withOpacity(0.5),
                          ],
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 14.r,
                        backgroundColor: PBMCTheme.scaffoldBackground,
                        child: Text(
                          (widget.post.author.isNotEmpty
                                  ? widget.post.author[0]
                                  : '?')
                              .toUpperCase(),
                          style: TextStyle(
                            color: PBMCTheme.textPrimary,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        widget.post.author,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: PBMCTheme.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.access_time,
                      size: 12.sp,
                      color: PBMCTheme.textSecondary,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      '${widget.post.readTime} • ${DateFormat('MMM d').format(widget.post.date)}',
                      style: TextStyle(
                        color: PBMCTheme.textSecondary,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BlogPost {
  final String id;
  final String title;
  final String summary;
  final String author;
  final DateTime date;
  final String category;
  final String readTime;
  bool isBookmarked;
  double progress;

  final List<String> keyPoints;
  final String expertTip;
  final String body;

  BlogPost({
    required this.id,
    required this.title,
    required this.summary,
    required this.author,
    required this.date,
    required this.category,
    required this.readTime,
    required this.isBookmarked,
    required this.progress,
    this.keyPoints = const [],
    this.expertTip = '',
    this.body = '',
  });

  BlogPost copyWith({
    String? id,
    String? title,
    String? summary,
    String? author,
    DateTime? date,
    String? category,
    String? readTime,
    bool? isBookmarked,
    double? progress,
    List<String>? keyPoints,
    String? expertTip,
    String? body,
  }) {
    return BlogPost(
      id: id ?? this.id,
      title: title ?? this.title,
      summary: summary ?? this.summary,
      author: author ?? this.author,
      date: date ?? this.date,
      category: category ?? this.category,
      readTime: readTime ?? this.readTime,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      progress: progress ?? this.progress,
      keyPoints: keyPoints ?? this.keyPoints,
      expertTip: expertTip ?? this.expertTip,
      body: body ?? this.body,
    );
  }
}
