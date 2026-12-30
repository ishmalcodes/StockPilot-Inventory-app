import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Default category presets offered when setting up a business workspace.
/// Existing accounts without a `categories` field keep working via fallback.
const Map<String, List<String>> kBusinessCategoryPresets = {
  'Supplements & Fitness': [
    'Protein',
    'Creatine',
    'Pre-workout',
    'Vitamins & Nutrition',
    'Shakers & Bottles',
    'Gym Accessories',
  ],
  'Grocery & Mart': [
    'Beverages',
    'Dairy & Bakery',
    'Snacks',
    'Grains & Staples',
    'Personal Care',
    'Household',
  ],
  'Electronics & Tech': [
    'Phones & Tablets',
    'Audio',
    'Chargers & Cables',
    'Accessories',
    'Components',
    'Other',
  ],
  'Pharmacy & Health': [
    'Medicines',
    'Vitamins',
    'First Aid',
    'Personal Care',
    'Baby Care',
    'Devices',
  ],
  'Clothing & Apparel': [
    'Tops',
    'Bottoms',
    'Footwear',
    'Outerwear',
    'Accessories',
    'Other',
  ],
  'General Retail': [
    'Popular',
    'Consumables',
    'Equipment',
    'Accessories',
    'Seasonal',
    'Other',
  ],
};

/// All login and shop-profile logic lives here so the screens stay simple.
class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static User? get currentUser => _auth.currentUser;
  static Stream<User?> get authChanges => _auth.authStateChanges();

  /// Creates the account, then saves the shop profile at users/{uid}.
  static Future<void> signUp({
    required String email,
    required String password,
    required String shopName,
    required String ownerName,
    String? businessType,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final preset = businessType != null
        ? kBusinessCategoryPresets[businessType]
        : null;
    await _db.collection('users').doc(cred.user!.uid).set({
      'shopName': shopName.trim(),
      'ownerName': ownerName.trim(),
      'email': email.trim(),
      if (businessType != null && businessType.trim().isNotEmpty)
        'businessType': businessType.trim(),
      'categories': ?preset,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  static Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Live shop profile of the signed-in user (shopName, ownerName, etc.).
  /// Emits null if the user has no profile document yet.
  static Stream<Map<String, dynamic>?> profileStream([String? uid]) {
    final targetUid = uid ?? _auth.currentUser?.uid;
    if (targetUid == null) return const Stream.empty();
    return _db.collection('users').doc(targetUid).snapshots().map(
          (doc) => doc.data(),
        );
  }

  /// Safely updates or creates the business profile on users/{uid} without
  /// overwriting existing fields like `saleCounter` or `createdAt`.
  static Future<void> saveBusinessProfile({
    required String shopName,
    required String ownerName,
    String? businessType,
    List<String>? categories,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No signed-in user');
    final data = <String, dynamic>{
      'shopName': shopName.trim(),
      'ownerName': ownerName.trim(),
      if (user.email != null && user.email!.isNotEmpty) 'email': user.email,
      if (businessType != null && businessType.trim().isNotEmpty)
        'businessType': businessType.trim(),
      'categories': ?categories,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _db
        .collection('users')
        .doc(user.uid)
        .set(data, SetOptions(merge: true));
  }

  /// Turns Firebase error codes into messages a shopkeeper understands.
  static String friendlyError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'Wrong email or password.';
        case 'email-already-in-use':
          return 'This email already has an account. Try logging in.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'invalid-email':
          return 'That email address does not look right.';
        case 'network-request-failed':
          return 'No internet connection. Please check and try again.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a minute and try again.';
        case 'operation-not-allowed':
          return 'Email login is not enabled in Firebase yet.';
        default:
          return 'Something went wrong (${e.code}). Please try again.';
      }
    }
    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'Account created, but the shop profile could not be saved. '
          'Publish the Firestore security rules, then try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}