import '../../core/router/app_routes.dart';
import '../owner/owner_session.dart';
import 'petcare_auth.dart';

String accountDestination(OwnerSession session) {
  if (session.requestedAccountType == null && !PetCareAuth.testing) return AppRoutes.accountType;
  if (session.requestedAccountType != null && session.requestedAccountType != 'PET_OWNER') return AppRoutes.professionalSetup;
  return session.name.trim().isEmpty || session.country.trim().isEmpty || session.city.trim().isEmpty
      ? AppRoutes.profileSetup : AppRoutes.dashboard;
}
