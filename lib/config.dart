/// Base URL of the Django REST Framework backend.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8000',
);

// ==========================================
// AUTHENTICATION API
// ==========================================

const String loginPath = '/api/auth/login/';
const String registerPath = '/api/auth/register/';
const String logoutPath = '/api/auth/logout/';
const String mePath = '/api/auth/me/';

const String loginUrl = '$apiBaseUrl$loginPath';
const String registerUrl = '$apiBaseUrl$registerPath';
const String logoutUrl = '$apiBaseUrl$logoutPath';
const String meUrl = '$apiBaseUrl$mePath';

// ==========================================
// REVIEW API
// ==========================================

const String reviewsPath = '/api/reviews/';

String reviewDetailPath(int reviewId) => '$reviewsPath$reviewId/';

String reviewEditPath(int reviewId) => '$reviewsPath$reviewId/edit/';

String reviewDeletePath(int reviewId) => '$reviewsPath$reviewId/delete/';

const String reviewsUrl = '$apiBaseUrl$reviewsPath';

// ==========================================
// PANTRY TRACKER API
// ==========================================

const String pantryUrl = '$apiBaseUrl/api/pantry/';

// ==========================================
// SMART SHOPPING LIST API
// ==========================================

const String shoppingUrl = '$apiBaseUrl/api/shopping/';
const String shoppingTransferUrl = '$apiBaseUrl/api/shopping/transfer/';
String shoppingToggleUrl(int id) => '$apiBaseUrl/api/shopping/$id/toggle/';
String shoppingDeleteUrl(int id) => '$apiBaseUrl/api/shopping/$id/delete/';
