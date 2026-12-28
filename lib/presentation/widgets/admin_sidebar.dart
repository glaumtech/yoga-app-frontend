import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import '../controllers/competition_controller.dart';
import '../../../core/utils/permission_store.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/storage_service.dart';

/// Admin and Sub-Admin persistent sidebar
/// Menu not needed for Juries
class AdminSidebar extends StatelessWidget {
  const AdminSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final permissionStore = Get.isRegistered<PermissionStore>()
        ? Get.find<PermissionStore>()
        : Get.put(PermissionStore());
    final currentUser = authController.currentUser.value;
    final currentLocation = GoRouterState.of(context).uri.path;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;
    final isLoggedIn =
        (StorageService.getString(AppConstants.tokenKey) ?? '').isNotEmpty;
    final displayName = (currentUser?.name ?? '').trim().isEmpty
        ? null
        : currentUser!.name.trim();

    return Container(
      width: isMobile ? double.infinity : (isTablet ? 120 : 250),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Header Section — tap logo/title to return to dashboard
            InkWell(
              onTap: permissionStore.canAccessAdminDashboard()
                  ? () => context.go(AppRoutes.adminDashboard)
                  : null,
              child: Container(
              padding: EdgeInsets.all(isMobile ? 16 : (isTablet ? 12 : 16)),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
              ),
              child: isTablet
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.self_improvement,
                            color: AppTheme.primaryColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Yogasana',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        if (isLoggedIn && displayName != null)
                          Text(
                            displayName.toLowerCase(),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 10,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                      ],
                    )
                  : Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(isMobile ? 10 : 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.self_improvement,
                            color: AppTheme.primaryColor,
                            size: isMobile ? 28 : 32,
                          ),
                        ),
                        SizedBox(width: isMobile ? 8 : 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Yogasana',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: isMobile ? 18 : 20,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (isLoggedIn && displayName != null)
                                Text(
                                  displayName.toLowerCase(),
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Colors.white.withOpacity(0.9),
                                        fontSize: isMobile ? 11 : 12,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            ),

            // Menu Items
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  if (permissionStore.canAccessAdminDashboard())
                    _buildMenuItem(
                      context,
                      title: 'DASHBOARD',
                      icon: Icons.dashboard,
                      route: AppRoutes.adminDashboard,
                      currentLocation: currentLocation,
                      onTap: () {
                        context.go(AppRoutes.adminDashboard);
                      },
                    ),
                  if (permissionStore.has('MENU_COMPETITIONS'))
                    _buildMenuItem(
                      context,
                      title: 'COMPETITIONS',
                      icon: Icons.event,
                      route: AppRoutes.createCompetition,
                      currentLocation: currentLocation,
                      onTap: () {
                        final competitionController =
                            Get.isRegistered<CompetitionController>()
                            ? Get.find<CompetitionController>()
                            : Get.put(CompetitionController());
                        // Force refresh master option GET APIs on menu click.
                        competitionController.loadOptions();
                        context.go(AppRoutes.createCompetition);
                      },
                    ),
                  if (permissionStore.has('MENU_USERS'))
                    _buildMenuItem(
                      context,
                      title: 'USERS',
                      icon: Icons.person_add,
                      route: AppRoutes.userManagement,
                      currentLocation: currentLocation,
                      onTap: () {
                        context.go(AppRoutes.userManagement);
                      },
                    ),
                  if (permissionStore.has('MENU_PARTICIPANTS'))
                    _buildMenuItem(
                      context,
                      title: 'PARTICIPANT REGISTRATION',
                      icon: Icons.person_add_alt_1,
                      route: AppRoutes.participantManagement,
                      currentLocation: currentLocation,
                      onTap: () {
                        context.go(AppRoutes.participantManagement);
                      },
                    ),
                  if (permissionStore.has('MENU_QUEUE_ADMIN'))
                    _buildMenuItem(
                      context,
                      title: 'QUEUE ADMIN',
                      icon: Icons.format_list_numbered,
                      route: AppRoutes.queueAdmin,
                      currentLocation: currentLocation,
                      onTap: () {
                        context.go(AppRoutes.queueAdmin);
                      },
                    ),
                  if (permissionStore.has('MENU_INSTITUTIONS'))
                    _buildMenuItem(
                      context,
                      title: 'INSTITUTIONS',
                      icon: Icons.school,
                      route: AppRoutes.schoolsList,
                      currentLocation: currentLocation,
                      onTap: () {
                        context.go(AppRoutes.schoolsList);
                      },
                    ),
                  if (permissionStore.has('MENU_REPORTS'))
                    _buildMenuItem(
                      context,
                      title: 'REPORTS',
                      icon: Icons.assessment,
                      route: AppRoutes.reports,
                      currentLocation: currentLocation,
                      onTap: () {
                        context.go(AppRoutes.reports);
                      },
                    ),
                  if (permissionStore.has('MENU_SETTINGS'))
                    _buildMenuItem(
                      context,
                      title: 'SETTINGS',
                      icon: Icons.settings,
                      route: AppRoutes.settings,
                      currentLocation: currentLocation,
                      onTap: () {
                        context.go(AppRoutes.settings);
                      },
                    ),
                  // SPONSORS menu hidden for now
                  // _buildMenuItem(
                  //   context,
                  //   title: 'SPONSORS',
                  //   icon: Icons.business,
                  //   route: AppRoutes.sponsors,
                  //   currentLocation: currentLocation,
                  //   onTap: () {
                  //     context.push(AppRoutes.sponsors);
                  //   },
                  // ),
                ],
              ),
            ),

            // Logout Button (only when logged in)
            if (isLoggedIn)
              Container(
                margin: const EdgeInsets.all(16),
                child: _buildLogoutButton(
                  context,
                  onTap: () async {
                    await authController.signOut();
                    if (context.mounted) {
                      context.go(AppRoutes.login);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String route,
    required String currentLocation,
    required VoidCallback onTap,
  }) {
    // Check if this menu item is active
    final isActive =
        currentLocation == route ||
        (route == AppRoutes.adminDashboard &&
            (currentLocation == AppRoutes.adminDashboard ||
                currentLocation.startsWith('${AppRoutes.adminDashboard}/'))) ||
        (route == AppRoutes.userManagement &&
            currentLocation.contains('/users')) ||
        (route == AppRoutes.participantManagement &&
            currentLocation.contains('/admin/participants')) ||
        (route == AppRoutes.createCompetition &&
            currentLocation.contains('/admin/competitions')) ||
        (route == AppRoutes.reports && currentLocation.contains('/reports')) ||
        (route == AppRoutes.settings &&
            currentLocation.contains('/admin/settings')) ||
        (route == AppRoutes.sponsors && currentLocation.contains('/sponsors'));

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : (isTablet ? 8 : 16),
          vertical: isMobile ? 12 : (isTablet ? 10 : 14),
        ),
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withOpacity(0.2) : Colors.transparent,
          border: Border(
            bottom: BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
          ),
        ),
        child: isTablet
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                      fontSize: 10,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(isMobile ? 6 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      icon,
                      color: Colors.white,
                      size: isMobile ? 20 : 24,
                    ),
                  ),
                  SizedBox(width: isMobile ? 12 : 16),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        fontSize: isMobile ? 13 : 15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.visible,
                      softWrap: true,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right,
                    color: Colors.white.withOpacity(0.7),
                    size: isMobile ? 18 : 20,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildLogoutButton(
    BuildContext context, {
    required VoidCallback onTap,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : (isTablet ? 8 : 16),
          vertical: isMobile ? 12 : (isTablet ? 10 : 14),
        ),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
        ),
        child: isTablet
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(Icons.logout, color: Colors.white, size: 18),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'LOGOUT',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                      fontSize: 10,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(isMobile ? 6 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.logout,
                      color: Colors.white,
                      size: isMobile ? 18 : 20,
                    ),
                  ),
                  SizedBox(width: isMobile ? 12 : 16),
                  Expanded(
                    child: Text(
                      'LOGOUT',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        fontSize: isMobile ? 13 : 14,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: Colors.white.withOpacity(0.7),
                    size: isMobile ? 18 : 20,
                  ),
                ],
              ),
      ),
    );
  }
}
