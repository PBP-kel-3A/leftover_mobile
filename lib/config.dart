/// Base URL of the Django REST Framework backend.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8000',
);

const String loginUrl = '$apiBaseUrl/api/auth/login/';
const String registerUrl = '$apiBaseUrl/api/auth/register/';
const String logoutUrl = '$apiBaseUrl/api/auth/logout/';

const String reviewsUrl = '$apiBaseUrl/api/reviews/';

const String pantryUrl = '$apiBaseUrl/api/pantry/';
