import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../services/notification_navigation.dart';

import 'package:provider/provider.dart';

import '../config/build_flags.dart';
import '../providers/auth_provider.dart';
import '../providers/contacts_provider_v2.dart';
import '../providers/groups_provider.dart';
import '../providers/messaging_provider.dart';
import '../theme/omni_design.dart';
import '../theme/omni_motion.dart';
import '../theme/omni_responsive.dart';
import '../widgets/common/liquid_glass.dart';
import 'contacts/contacts_screen_v2.dart';
import 'groups/groups_screen.dart';
import 'settings/settings_screen.dart';
import 'messaging/conversation_screen.dart';
import 'messaging/messages_list_page.dart';
import 'groups/create_group_screen.dart';
import 'transcription_screen.dart';
import 'subscription_screen.dart';
import 'settings/statistics_screen.dart';

/// ─── MAIN DASHBOARD SCREEN ───────────────────────────────────────────────────
/// Single source of truth for the dashboard.
/// On web (wide): shows sidebar + content.
/// On mobile: shows bottom nav bar.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    // L'application a été ouverte par le tap sur une notification : la
    // conversation était en attente que l'interface existe. On l'ouvre ici,
    // une fois l'utilisateur authentifié et le tableau de bord monté.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationNavigation.instance.traiterConversationEnAttente().catchError(
        (Object e) {
          debugPrint('[Notification] ouverture différée impossible : $e');
        },
      );
      // `/api/auth/me` ne renvoie pas toujours `isSubscribed`, ce qui rendrait
      // l'état Premium faux (compte abonné affiché comme non abonné). On relit
      // donc le statut sur le serveur, après l'affichage de l'écran :
      // l'appel ne bloque jamais l'interface et un échec laisse l'état
      // précédent en place.
      final auth = context.read<AuthProvider>();
      if (auth.isLoggedIn) {
        auth.rafraichirStatutPremium();
      }
    });
  }

  final List<_NavItem> _navItems = const [
    _NavItem(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      label: 'Messages',
    ),
    _NavItem(
      icon: Icons.contacts_outlined,
      activeIcon: Icons.contacts,
      label: 'Contacts',
    ),
    _NavItem(
      icon: Icons.group_outlined,
      activeIcon: Icons.group,
      label: 'Groupes',
    ),
    _NavItem(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      label: 'Paramètres',
    ),
  ];

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return const MessagesListPage();
      case 1:
        return const ContactsScreenV2();
      case 2:
        return const GroupsScreen();
      case 3:
        return const SettingsScreen();
      default:
        return const MessagesListPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWideScreen = kIsWeb && MediaQuery.of(context).size.width >= 768;

    if (isWideScreen) {
      return _buildWebLayout();
    }
    return _buildMobileLayout();
  }

  Widget _buildMobileLayout() {
    // CORRECTION safe-area (Session 9) — étendue à iOS natif :
    // - Safari iPhone (PWA) : la barre du navigateur chevauche le bas de
    //   l'interface ; Flutter web ne gère pas env(safe-area-inset-bottom).
    // - iOS natif : l'indicateur d'accueil (barre horizontale en bas des
    //   iPhone sans bouton) recouvre la barre de navigation et capte une
    //   partie des appuis. MediaQuery.viewPadding.bottom vaut alors ~34 pt.
    // - Android : cette valeur est nulle en navigation 3 boutons comme en
    //   navigation gestuelle → aucun changement visuel.
    // La valeur est appliquée uniquement si elle est non nulle, donc sans
    // effet sur les appareils qui n'en ont pas besoin.
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

    final c = OmniCouleurs.of(context);

    return Scaffold(
      backgroundColor: c.estNova
          ? Colors.transparent
          : Theme.of(context).colorScheme.surface,
      // Le contenu passe sous la barre flottante : c'est ce qui rend le flou
      // utile, puisqu'il y a réellement quelque chose à flouter dessous.
      extendBody: c.estNova,
      body: IndexedStack(
        index: _selectedIndex,
        children: List.generate(4, _buildPage),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Barre en verre détachée des bords. Le pouce n'atteint pas le haut
          // d'un écran de 6,7 pouces : les destinations restent en bas, et
          // l'onglet actif est peint dans le dégradé de la variante courante.
          c.estNova
              ? OmniBarreFlottante(
                  index: _selectedIndex,
                  onTap: (i) => setState(() => _selectedIndex = i),
                  inclureZoneSur: false,
                  onglets: _navItems
                      .map(
                        (item) => OmniOnglet(
                          icone: item.icon,
                          iconeActive: item.activeIcon,
                          libelle: item.label,
                        ),
                      )
                      .toList(),
                )
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  elevation: 0,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  surfaceTintColor: Colors.transparent,
                  destinations: _navItems
                      .map(
                        (item) => NavigationDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(item.activeIcon),
                          label: item.label,
                        ),
                      )
                      .toList(),
                ),
          // Padding safe-area pour Safari iPhone (browser chrome en bas)
          if (bottomPadding > 0) SizedBox(height: bottomPadding),
        ],
      ),
    );
  }

  Widget _buildWebLayout() {
    return Scaffold(
      backgroundColor: const Color(0xFF080c14),
      body: Row(
        children: [
          // Sidebar
          _WebSidebarWidget(
            selectedIndex: _selectedIndex,
            navItems: _navItems,
            onSelect: (i) => setState(() => _selectedIndex = i),
          ),
          // Content
          Expanded(
            child: Column(
              children: [
                _WebHeaderWidget(
                  selectedIndex: _selectedIndex,
                  navItems: _navItems,
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: List.generate(4, _buildPage),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Nav Item data class ──────────────────────────────────────────────────────
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

// ─── Web Sidebar ──────────────────────────────────────────────────────────────
class _WebSidebarWidget extends StatelessWidget {
  final int selectedIndex;
  final List<_NavItem> navItems;
  final ValueChanged<int> onSelect;

  const _WebSidebarWidget({
    required this.selectedIndex,
    required this.navItems,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      color: const Color(0xFF0f1520),
      child: Column(
        children: [
          // Logo
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00D4FF), Color(0xFF0066FF)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.sms_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'OmniSMS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 8),
          // Nav items
          ...List.generate(navItems.length, (i) {
            final item = navItems[i];
            final isSelected = selectedIndex == i;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF00D4FF).withOpacity(0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: isSelected
                    ? Border.all(
                        color: const Color(0xFF00D4FF).withOpacity(0.3),
                      )
                    : null,
              ),
              child: ListTile(
                leading: Icon(
                  isSelected ? item.activeIcon : item.icon,
                  color: isSelected
                      ? const Color(0xFF00D4FF)
                      : const Color(0xFF6b7a96),
                  size: 22,
                ),
                title: Text(
                  item.label,
                  style: TextStyle(
                    color: isSelected
                        ? const Color(0xFFe8edf5)
                        : const Color(0xFF6b7a96),
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
                onTap: () => onSelect(i),
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            );
          }),
          const Spacer(),
          // Logout button
          Consumer<AuthProvider>(
            builder: (ctx, auth, _) => Container(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                leading: const Icon(Icons.logout, color: Colors.red, size: 20),
                title: const Text(
                  'Déconnexion',
                  style: TextStyle(color: Colors.red, fontSize: 14),
                ),
                onTap: () async {
                  await auth.logout();
                  if (ctx.mounted) {
                    Navigator.of(ctx).pushReplacementNamed('/login');
                  }
                },
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ─── Web Header ───────────────────────────────────────────────────────────────
class _WebHeaderWidget extends StatelessWidget {
  final int selectedIndex;
  final List<_NavItem> navItems;

  const _WebHeaderWidget({required this.selectedIndex, required this.navItems});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (ctx, auth, _) {
        final user = auth.currentUser;
        return Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          color: const Color(0xFF0f1520),
          child: Row(
            children: [
              Text(
                navItems[selectedIndex].label,
                style: const TextStyle(
                  color: Color(0xFFe8edf5),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              // Online dot
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'En ligne',
                      style: TextStyle(color: Colors.green, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (user != null) ...[
                const SizedBox(width: 16),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFF00D4FF),
                  child: Text(
                    user.name?.isNotEmpty == true
                        ? user.name![0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  user.name ?? 'Utilisateur',
                  style: const TextStyle(
                    color: Color(0xFFe8edf5),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ─── DASHBOARD HOME PAGE ──────────────────────────────────────────────────────
class DashboardHomePage extends StatelessWidget {
  const DashboardHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isWeb = kIsWeb && MediaQuery.of(context).size.width >= 768;

    // ⚠️ Le rendu **web** est conservé à l'identique. La refonte V3 ne
    // concerne que les applications Android (APK) et iOS (IPA) ; la PWA
    // garde exactement son interface, ses couleurs et sa mise en page.
    if (isWeb) return const _VueWebInchangee();

    return const _AccueilMobileV3();
  }
}

// ─── Vue web : strictement inchangée ───────────────────────────────────────

/// Reproduction exacte de l'ancien affichage web.
///
/// Ce bloc est figé volontairement : aucune couleur, aucun espacement et
/// aucune animation n'y sont modifiés, conformément à la consigne de ne pas
/// toucher à l'expérience PWA.
class _VueWebInchangee extends StatelessWidget {
  const _VueWebInchangee();

  @override
  Widget build(BuildContext context) {
    const isWeb = true;

    return Scaffold(
      backgroundColor: const Color(0xFF080c14),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(context, isWeb),
            const SizedBox(height: 24),
            _buildStatsRow(context, isWeb),
            const SizedBox(height: 24),
            Text(
              'Actions rapides',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFFe8edf5),
              ),
            ),
            const SizedBox(height: 16),
            _buildQuickAction(
              context,
              'Nouveau message',
              Icons.add_comment,
              const Color(0xFF00D4FF),
              isWeb,
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ConversationScreen(
                    conversationId: 'new',
                    contactId: 'new',
                    contactName: 'Nouveau message',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildQuickAction(
              context,
              'Créer un groupe',
              Icons.group_add,
              const Color(0xFF0066FF),
              isWeb,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildQuickAction(
              context,
              'Transcription vocale',
              Icons.mic,
              Colors.orange,
              isWeb,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TranscriptionScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildQuickAction(
              context,
              'Statistiques',
              Icons.bar_chart,
              Colors.purple,
              isWeb,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StatisticsScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _buildQuickAction(
              context,
              // Binaires soumis aux magasins : l'intitulé annonce ce que
              // l'écran fait réellement (consulter l'état du compte), pas une
              // offre à acheter.
              kStoreBuild ? 'Premium' : 'Abonnement',
              Icons.workspace_premium,
              const Color(0xFFFFD700),
              isWeb,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Helpers historiques, strictement inchangés ────────────────────────
  // Ils ne sont plus utilisés que par la vue web figée.

  Widget _buildWelcomeCard(BuildContext context, bool isWeb) {
    return Consumer<AuthProvider>(
      builder: (ctx, auth, _) => Card(
        elevation: 2,
        color: isWeb ? const Color(0xFF0f1520) : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00D4FF), Color(0xFF0066FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bienvenue${auth.currentUser?.name != null ? ", ${auth.currentUser!.name}" : ""}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'OmniSMS : messagerie sécurisée et moderne',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, bool isWeb) {
    final stats = [
      ('Messages', '0', Icons.message, Colors.blue),
      ('Contacts', '0', Icons.contacts, Colors.green),
      ('Groupes', '0', Icons.group, Colors.orange),
      ('Crédits', '0', Icons.credit_card, const Color(0xFF00D4FF)),
    ];

    if (isWeb) {
      return Row(
        children: stats
            .map(
              (s) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: _buildStatCard(context, s.$1, s.$2, s.$3, s.$4, isWeb),
                ),
              ),
            )
            .toList(),
      );
    }

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context,
            stats[0].$1,
            stats[0].$2,
            stats[0].$3,
            stats[0].$4,
            isWeb,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            stats[1].$1,
            stats[1].$2,
            stats[1].$3,
            stats[1].$4,
            isWeb,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    bool isWeb,
  ) {
    return Card(
      color: isWeb ? const Color(0xFF0f1520) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isWeb ? const Color(0xFFe8edf5) : null,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                color: isWeb ? const Color(0xFF6b7a96) : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    bool isWeb,
    VoidCallback onTap,
  ) {
    return Card(
      color: isWeb ? const Color(0xFF0f1520) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isWeb ? const Color(0xFFe8edf5) : null,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: isWeb ? const Color(0xFF6b7a96) : Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Vue mobile V3 ─────────────────────────────────────────────────────────

/// Accueil mobile OmniSMS V3.
///
/// Trois blocs, dans l'ordre d'importance décroissante :
/// 1. une carte d'accueil qui salue l'utilisateur ;
/// 2. des compteurs **réels** (conversations, contacts, groupes, crédits) ;
/// 3. les actions rapides.
///
/// Les valeurs ne sont jamais inventées : chaque compteur provient d'un
/// fournisseur alimenté par le backend. Là où aucune donnée n'existe, le
/// chiffre affiché est « — » et non un zéro de complaisance.
class _AccueilMobileV3 extends StatelessWidget {
  const _AccueilMobileV3();

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: OmniFondAurore(
        child: SafeArea(
          child: OmniContenuCentre(
            child: ListView(
              padding: const EdgeInsets.only(
                top: OmniEspace.l,
                bottom: OmniEspace.xxxl,
              ),
              children: const [
                _CarteAccueil(),
                SizedBox(height: OmniEspace.xl),
                _GrilleCompteurs(),
                SizedBox(height: OmniEspace.xxl),
                _TitreSection(titre: 'Actions rapides'),
                SizedBox(height: OmniEspace.m),
                _ActionsRapides(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Titre de section, aligné sur l'échelle typographique V3.
class _TitreSection extends StatelessWidget {
  const _TitreSection({required this.titre});

  final String titre;

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    return Text(titre, style: OmniTypo.sousTitre.copyWith(color: c.texte));
  }
}

/// Carte d'accueil : dégradé de marque, nom réel de l'utilisateur.
class _CarteAccueil extends StatelessWidget {
  const _CarteAccueil();

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);

    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final nom = auth.currentUser?.name?.trim();
        final accueil = nom != null && nom.isNotEmpty ? nom : 'vous';

        return OmniApparition(
          child: Container(
            decoration: BoxDecoration(
              gradient:
                  Theme.of(context).extension<OmniJetons>()?.degradeAurore ??
                  c.degradeAurore,
              borderRadius: OmniRayon.carte,
              boxShadow: [
                BoxShadow(
                  color: c.accent.withValues(alpha: 0.28),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            padding: const EdgeInsets.all(OmniEspace.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bonjour $accueil',
                  style: OmniTypo.titre.copyWith(color: c.surAccent),
                ),
                const SizedBox(height: OmniEspace.xs),
                Text(
                  'Messagerie unifiée : SMS, groupes et messages internes.',
                  style: OmniTypo.secondaire.copyWith(
                    color: c.surAccent.withValues(alpha: 0.86),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Grille de compteurs réels, en cascade.
class _GrilleCompteurs extends StatelessWidget {
  const _GrilleCompteurs();

  @override
  Widget build(BuildContext context) {
    return Consumer<MessagingProvider>(
      builder: (context, messagerie, _) {
        return Consumer<ContactsProviderV2>(
          builder: (context, contacts, _) {
            return Consumer<GroupsProvider>(
              builder: (context, groupes, _) {
                return Consumer<AuthProvider>(
                  builder: (context, auth, _) {
                    // Données réelles uniquement : aucun compteur n'est
                    // estimé ni mis en scène.
                    final cartes = <_DonneeCompteur>[
                      _DonneeCompteur(
                        titre: 'Conversations',
                        valeur: messagerie.conversations.length,
                        icone: Icons.forum_rounded,
                      ),
                      _DonneeCompteur(
                        titre: 'Contacts',
                        valeur: contacts.contacts.length,
                        icone: Icons.contacts_rounded,
                      ),
                      _DonneeCompteur(
                        titre: 'Groupes',
                        valeur: groupes.groups.length,
                        icone: Icons.groups_rounded,
                      ),
                      _DonneeCompteur(
                        titre: 'Crédits',
                        valeur: auth.currentUser?.credits.round(),
                        icone: Icons.credit_card_rounded,
                      ),
                    ];

                    return LayoutBuilder(
                      builder: (context, contraintes) {
                        // Deux colonnes sur téléphone, trois dès que la
                        // largeur le permet (paysage, pliable).
                        final colonnes = contraintes.maxWidth >= 520 ? 4 : 2;
                        final largeur =
                            (contraintes.maxWidth - (colonnes - 1) * 12) /
                            colonnes;

                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (var i = 0; i < cartes.length; i++)
                              SizedBox(
                                width: largeur,
                                child: OmniApparitionEspacee(
                                  index: i,
                                  child: _CarteCompteur(donnee: cartes[i]),
                                ),
                              ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Valeur d'un compteur : `null` signifie « inconnue », jamais zéro.
class _DonneeCompteur {
  const _DonneeCompteur({
    required this.titre,
    required this.valeur,
    required this.icone,
  });

  final String titre;
  final int? valeur;
  final IconData icone;
}

class _CarteCompteur extends StatelessWidget {
  const _CarteCompteur({required this.donnee});

  final _DonneeCompteur donnee;

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    final connue = donnee.valeur != null;

    return Container(
      decoration: OmniDecor.carte(c),
      padding: const EdgeInsets.all(OmniEspace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: c.accentDoux,
              borderRadius: OmniRayon.champ,
            ),
            child: Icon(donnee.icone, color: c.accent, size: 20),
          ),
          const SizedBox(height: OmniEspace.m),
          if (connue)
            OmniCompteurAnime(
              valeur: donnee.valeur!,
              style: OmniTypo.titre.copyWith(color: c.texte),
            )
          else
            // Aucune donnée : on l'affiche, on n'invente pas un zéro.
            Text('…', style: OmniTypo.titre.copyWith(color: c.texteEstompe)),
          const SizedBox(height: 2),
          Text(
            donnee.titre,
            style: OmniTypo.micro.copyWith(color: c.texteSecondaire),
          ),
        ],
      ),
    );
  }
}

/// Actions rapides : mêmes destinations qu'avant, présentation V3.
class _ActionsRapides extends StatelessWidget {
  const _ActionsRapides();

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);

    final actions = <_ActionRapide>[
      _ActionRapide(
        titre: 'Nouveau message',
        sousTitre: 'Écrire à un contact',
        icone: Icons.add_comment_rounded,
        onTap: () => Navigator.push(
          context,
          OmniRoute<void>(
            builder: (_) => const ConversationScreen(
              conversationId: 'new',
              contactId: 'new',
              contactName: 'Nouveau message',
            ),
          ),
        ),
      ),
      _ActionRapide(
        titre: 'Créer un groupe',
        sousTitre: 'Réunir plusieurs contacts',
        icone: Icons.group_add_rounded,
        onTap: () => Navigator.push(
          context,
          OmniRoute<void>(builder: (_) => const CreateGroupScreen()),
        ),
      ),
      _ActionRapide(
        titre: 'Transcription vocale',
        sousTitre: 'Convertir un audio en texte',
        icone: Icons.mic_rounded,
        onTap: () => Navigator.push(
          context,
          OmniRoute<void>(builder: (_) => const TranscriptionScreen()),
        ),
      ),
      _ActionRapide(
        titre: 'Statistiques',
        sousTitre: 'Votre activité',
        icone: Icons.bar_chart_rounded,
        onTap: () => Navigator.push(
          context,
          OmniRoute<void>(builder: (_) => const StatisticsScreen()),
        ),
      ),
      _ActionRapide(
        // Binaires soumis aux magasins : « Formules et avantages » annoncerait
        // une offre à acheter dans l'application, ce que les règles des deux
        // magasins interdisent. L'intitulé décrit alors ce que l'écran fait
        // réellement.
        titre: kStoreBuild ? 'Premium' : 'Abonnement',
        sousTitre: kStoreBuild
            ? 'Statut de votre compte'
            : 'Formules et avantages',
        icone: Icons.workspace_premium_rounded,
        onTap: () => Navigator.push(
          context,
          OmniRoute<void>(builder: (_) => const SubscriptionScreen()),
        ),
      ),
    ];

    return Column(
      children: [
        for (var i = 0; i < actions.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: OmniEspace.s),
            child: OmniApparitionEspacee(
              index: i,
              child: OmniPression(
                borderRadius: OmniRayon.carte,
                onTap: actions[i].onTap,
                child: Container(
                  decoration: OmniDecor.carte(c),
                  padding: const EdgeInsets.all(OmniEspace.m),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c.accentDoux,
                          borderRadius: OmniRayon.champ,
                        ),
                        child: Icon(
                          actions[i].icone,
                          color: c.accent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: OmniEspace.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              actions[i].titre,
                              style: OmniTypo.corpsGras.copyWith(
                                color: c.texte,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              actions[i].sousTitre,
                              style: OmniTypo.micro.copyWith(
                                color: c.texteSecondaire,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: c.texteEstompe,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ActionRapide {
  const _ActionRapide({
    required this.titre,
    required this.sousTitre,
    required this.icone,
    required this.onTap,
  });

  final String titre;
  final String sousTitre;
  final IconData icone;
  final VoidCallback onTap;
}
