import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../../../wishlist/presentation/viewmodels/wishlist_viewmodel.dart';

class HomeFloatingNavigation extends ConsumerWidget {
  const HomeFloatingNavigation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    final cartItemCount = ref.watch(
      cartViewModelProvider.select(
        (asyncValue) => asyncValue.value?.totalItems ?? 0,
      ),
    );

    final wishlistItemCount = ref.watch(
      wishlistViewModelProvider.select(
        (asyncValue) => asyncValue.value?.wishlist?.items.length ?? 0,
      ),
    );

    final currentPath = GoRouterState.of(context).uri.path;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Material(
          color: colorScheme.surface,
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(28),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                _NavigationItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  selected: currentPath == '/home',
                  onTap: () => context.go('/home'),
                ),
                _NavigationItem(
                  icon: Icons.shopping_cart_outlined,
                  label: 'Cart',
                  selected: currentPath == '/cart',
                  badgeCount: cartItemCount,
                  onTap: () => context.go('/cart'),
                ),
                _NavigationItem(
                  icon: Icons.favorite_border_rounded,
                  label: 'Favourite',
                  selected: currentPath == '/wishlist',
                  badgeCount: wishlistItemCount,
                  onTap: () => context.go('/wishlist'),
                ),
                _NavigationItem(
                  icon: Icons.receipt_long_outlined,
                  label: 'Orders',
                  selected: currentPath == '/orders',
                  onTap: () => context.go('/orders'),
                ),
                _NavigationItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Profile',
                  selected: currentPath == '/profile',
                  onTap: () => context.go('/profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final itemColor = selected
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: badgeCount > 0,
              label: Text(badgeCount > 99 ? '99+' : '$badgeCount'),
              child: Icon(icon, size: 25, color: itemColor),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: itemColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
