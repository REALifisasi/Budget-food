import '/resources/pages/main_page.dart';
import '/resources/pages/splash_page.dart';
import '/resources/pages/budget_food_page.dart';
import '/resources/pages/not_found_page.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* App Router
|--------------------------------------------------------------------------
| * [Tip] Create pages faster 🚀
| Terminal: "metro make:page profile_page"

| Learn more https://nylo.dev/docs/7.x/router
|-------------------------------------------------------------------------- */

appRouter() => nyRoutes((router) {
      router.add(SplashPage.path).initialRoute();
      router.add(MainPage.path);
      router.add(BudgetFoodPage.path);

      router.add(NotFoundPage.path).unknownRoute();
});
