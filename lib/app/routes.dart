/// Route paths in one place. Product keys contain a colon (`api:123`), which is replaced by `~` inside URLs.
class Routes {
  Routes._();

  static const onboarding = '/onboarding';
  static const home = '/home';
  static const explore = '/explore';
  static const routine = '/routine';
  static const discover = '/discover';
  static const profile = '/profile';
  static const questionnaire = '/routine/questionnaire';
  static const journal = '/profile/journal';
  static const adminLogin = '/admin/login';
  static const admin = '/admin';

  static String product(String key) => '/product/${key.replaceFirst(':', '~')}';
  static String keyFromRouteId(String id) => id.replaceFirst('~', ':');
  static String ingredient(String slug) => '/ingredient/$slug';
  static String routineEdit(String id) => '/routine/edit/$id';
  static String journalEdit(String id) => '/profile/journal/edit/$id';
  static String discoverTab(String tab) => '/discover?tab=$tab';
  static String adminProduct(String id) => '/admin/product/${id.replaceFirst(':', '~')}';
  static String adminIngredient(String slug) => '/admin/ingredient/$slug';
}
