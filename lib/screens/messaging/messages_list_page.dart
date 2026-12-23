import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:provider/provider.dart';

import '../../l10n/organization_strings.dart';
import '../../models/models.dart';
import '../../providers/messaging_provider.dart';
import '../../services/presence_service.dart';
import '../../theme/omni_design.dart';
import '../../theme/omni_motion.dart';
import '../../theme/omni_responsive.dart';
import '../../widgets/common/liquid_glass.dart';
import '../../widgets/common/avatar_image.dart';
import '../organizations/organizations_screen.dart';
import 'conversation_screen.dart';

/// ⚠️ Écran mobile (APK / IPA). La PWA conserve sa propre interface.

/// Liste des conversations — écran d'accueil de la messagerie.
///
/// Source des données : `GET /api/messages` via [MessagingProvider].
/// Chaque ligne affiche l'avatar, le nom, l'aperçu du dernier message,
/// l'horodatage et le compteur de non-lus. Un appui ouvre
/// [ConversationScreen] et marque la conversation comme lue.
///
/// Refonte 2026 : recherche locale, hiérarchie typographique, états de
/// chargement / vide / erreur soignés, aucune couleur codée en dur.
class MessagesListPage extends StatefulWidget {
  const MessagesListPage({super.key});

  @override
  State<MessagesListPage> createState() => _MessagesListPageState();
}

class _MessagesListPageState extends State<MessagesListPage> {
  final TextEditingController _rechercheController = TextEditingController();
  String _filtre = '';

  /// Contacts dont la présence est suivie (jamais les groupes : la présence
  /// d'un groupe n'a pas de sens). La source est le backend, via Socket.IO.
  final Set<String> _uidsSuivis = <String>{};

  /// Référence capturée : on ne doit pas utiliser `context` dans `dispose()`.
  PresenceService? _presence;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _presence ??= context.read<PresenceService>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<MessagingProvider>().loadConversations();
      }
    });
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    // Libération du suivi : sans cela, le minuteur de rafraîchissement
    // continuerait de tourner après la fermeture de l'écran.
    for (final uid in _uidsSuivis) {
      _presence?.unwatch(uid);
    }
    _uidsSuivis.clear();
    super.dispose();
  }

  /// Demande au backend le suivi de présence des contacts réellement affichés.
  ///
  /// Sûr pendant le build : `watch()`/`unwatch()` n'appellent jamais
  /// `notifyListeners()` de façon synchrone (la réponse arrive en asynchrone).
  void _suivrePresences(List<ConversationModel> conversations) {
    final presence = _presence ?? context.read<PresenceService>();
    final voulus = <String>{
      for (final conv in conversations)
        if (!conv.isGroup && conv.otherUserId.isNotEmpty) conv.otherUserId,
    };

    for (final uid in voulus.difference(_uidsSuivis)) {
      presence.watch(uid);
    }
    for (final uid in _uidsSuivis.difference(voulus)) {
      presence.unwatch(uid);
    }
    _uidsSuivis
      ..clear()
      ..addAll(voulus);
  }

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    final estLarge = kIsWeb && MediaQuery.of(context).size.width >= 768;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: OmniFondAurore(
        child: SafeArea(
          child: Column(
            children: [
              _EnTete(
                controller: _rechercheController,
                onChanged: (v) =>
                    setState(() => _filtre = v.trim().toLowerCase()),
                onEffacer: () {
                  _rechercheController.clear();
                  setState(() => _filtre = '');
                },
              ),
              Expanded(
                child: Consumer<MessagingProvider>(
                  builder: (context, provider, _) {
                    if (provider.isLoadingConversations &&
                        provider.conversations.isEmpty) {
                      return const _ChargementListe();
                    }

                    if (provider.conversationsError != null &&
                        provider.conversations.isEmpty) {
                      return _ErreurListe(
                        message: provider.conversationsError!,
                        onReessayer: provider.loadConversations,
                      );
                    }

                    final conversations = _filtrer(provider.conversations);

                    if (provider.conversations.isEmpty) {
                      return _VideListe(
                        onRafraichir: provider.loadConversations,
                      );
                    }

                    if (conversations.isEmpty) {
                      return _AucunResultat(filtre: _filtre);
                    }

                    // Présence réelle : suit les contacts affichés, pas plus.
                    _suivrePresences(conversations);

                    // V3 — la liste apparaît en cascade : l'œil est guidé du
                    // haut vers le bas et l'écran semble se construire au lieu
                    // d'apparaître d'un bloc. Le décalage est plafonné (voir
                    // OmniApparitionEspacee) pour qu'une longue liste ne
                    // paraisse jamais lente.
                    return RefreshIndicator(
                      color: c.accent,
                      backgroundColor: c.surface,
                      onRefresh: () => provider.loadConversations(),
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        // 100 en bas : la barre de navigation flottante du
                        // dashboard recouvre le contenu (extendBody). Sans cette
                        // marge, la dernière conversation serait masquée.
                        padding: EdgeInsets.only(
                          bottom: estLarge ? 24 : (c.estNova ? 100 : 8),
                          top: 4,
                        ),
                        itemCount: conversations.length,
                        itemBuilder: (context, index) {
                          final conv = conversations[index];
                          return OmniApparitionEspacee(
                            index: index,
                            child: OmniPression(
                              // La navigation et le retour haptique sont portés
                              // par la carte : l'enveloppe n'ajoute que la
                              // contraction au toucher, sans doubler le geste.
                              haptique: false,
                              child: _LigneConversation(
                                conversation: conv,
                                onTap: () => _ouvrirConversation(context, conv),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Filtre local (nom, nom du groupe, aperçu du dernier message).
  List<ConversationModel> _filtrer(List<ConversationModel> source) {
    if (_filtre.isEmpty) return source;
    return source.where((conv) {
      final nom = conv.displayName.toLowerCase();
      final apercu = (conv.lastMessage ?? '').toLowerCase();
      return nom.contains(_filtre) || apercu.contains(_filtre);
    }).toList();
  }

  void _ouvrirConversation(BuildContext context, ConversationModel conv) {
    final provider = context.read<MessagingProvider>();
    provider.setActiveConversation(conv.id);
    provider.markConversationAsRead(conv.id);
    // Retour haptique confirmant la prise en compte de l'appui : ici le
    // geste est certain, on n'est pas en train de faire défiler la liste.
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      // V3 — transition « axe partagé » : l'écran de conversation avance
      // par-dessus la liste, ce qui matérialise le lien d'un écran à
      // l'autre. Durée 500 ms, courbe d'entrée Material.
      OmniRoute<void>(
        type: OmniTypeTransition.axePartage,
        builder: (_) => ConversationScreen(
          conversationId: conv.id,
          contactId: conv.otherUserId,
          contactName: conv.displayName,
          contactImageUrl: conv.otherUserPhotoUrl,
          isGroup: conv.isGroup,
        ),
      ),
    ).then((_) {
      // La conversation n'est plus active : on libère l'état.
      if (mounted)
        context.read<MessagingProvider>().setActiveConversation(null);
    });
  }
}

// ─── En-tête (titre, compteur, recherche) ──────────────────────────────────
class _EnTete extends StatelessWidget {
  const _EnTete({
    required this.controller,
    required this.onChanged,
    required this.onEffacer,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onEffacer;

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);

    // En Nova l'en-tête est transparent pour ne pas couper l'aurore ; en
    // Classique il garde son fond plein d'origine.
    return Container(
      decoration: BoxDecoration(
        color: c.estNova ? Colors.transparent : c.fond,
        border: Border(bottom: BorderSide(color: c.contour)),
      ),
      padding: const EdgeInsets.fromLTRB(
        OmniEspace.l,
        OmniEspace.m,
        OmniEspace.l,
        OmniEspace.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Messages',
                  style: OmniTypo.display.copyWith(color: c.texte),
                ),
              ),
              Consumer<MessagingProvider>(
                builder: (context, provider, _) {
                  final nonLus = provider.conversations.fold<int>(
                    0,
                    (total, conv) => total + conv.unreadCount,
                  );
                  if (nonLus == 0) {
                    return IconButton(
                      onPressed: provider.isLoadingConversations
                          ? null
                          : provider.loadConversations,
                      icon: provider.isLoadingConversations
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: c.accent,
                              ),
                            )
                          : Icon(
                              Icons.refresh_rounded,
                              color: c.texteSecondaire,
                            ),
                      tooltip: 'Actualiser',
                    );
                  }
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: c.accentDoux,
                          borderRadius: OmniRayon.pill,
                        ),
                        child: Text(
                          '$nonLus non lu${nonLus > 1 ? 's' : ''}',
                          style: OmniTypo.micro.copyWith(color: c.accent),
                        ),
                      ),
                      IconButton(
                        onPressed: provider.isLoadingConversations
                            ? null
                            : provider.loadConversations,
                        icon: Icon(
                          Icons.refresh_rounded,
                          color: c.texteSecondaire,
                        ),
                        tooltip: 'Actualiser',
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: OmniEspace.m),
          const _BoutonOrganisation(),
          const SizedBox(height: OmniEspace.m),
          // ── Recherche ──
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, valeur, _) {
              final actif = valeur.text.isNotEmpty;
              return TextField(
                controller: controller,
                onChanged: onChanged,
                style: OmniTypo.corps.copyWith(color: c.texte),
                cursorColor: c.accent,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Rechercher une conversation',
                  hintStyle: OmniTypo.corps.copyWith(color: c.texteEstompe),
                  filled: true,
                  fillColor: c.surfaceVariante,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: c.texteEstompe,
                    size: 20,
                  ),
                  suffixIcon: actif
                      ? IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: c.texteEstompe,
                            size: 18,
                          ),
                          onPressed: onEffacer,
                          tooltip: 'Effacer',
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: OmniRayon.champ,
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: OmniRayon.champ,
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: OmniRayon.champ,
                    borderSide: BorderSide(color: c.accent, width: 1.4),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─── Accès aux organisations ───────────────────────────────────────────────
/// Unique point d'entrée de la fonctionnalité Organisation : il ouvre l'écran
/// existant, qui conserve sa logique, ses données et ses permissions.
class _BoutonOrganisation extends StatelessWidget {
  const _BoutonOrganisation();

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    final textes = OrganizationStrings(
      View.of(context).platformDispatcher.locale,
    );

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        key: const Key('accueil-organisations'),
        onPressed: () => Navigator.push(
          context,
          OmniRoute<void>(builder: (_) => const OrganizationsScreen()),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.surAccent,
          minimumSize: const Size.fromHeight(48),
          shape: const RoundedRectangleBorder(borderRadius: OmniRayon.champ),
        ),
        icon: const Icon(Icons.business_rounded, size: 20),
        label: Text(textes.title, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

// ─── Ligne de conversation ─────────────────────────────────────────────────
/// Avatar d'une conversation, avec pastille de présence **réelle**.
///
/// La pastille n'apparaît QUE si le backend a confirmé une session active
/// (`PresenceState.online`). Trois états, jamais devinés :
///   • en ligne   → pastille verte ;
///   • hors ligne → aucune pastille (l'absence n'est pas un indicateur) ;
///   • inconnu    → aucune pastille (ce n'est surtout pas « hors ligne »).
/// Un jeton FCM/APNs ne prouve rien : il n'est jamais utilisé ici.
class _AvatarAvecPresence extends StatelessWidget {
  const _AvatarAvecPresence({
    required this.imageUrl,
    required this.nom,
    required this.uid,
    required this.estGroupe,
  });

  final String? imageUrl;
  final String nom;
  final String uid;
  final bool estGroupe;

  @override
  Widget build(BuildContext context) {
    final avatar = UserAvatar(
      imageUrl: imageUrl,
      name: nom,
      size: 56,
      isGroup: estGroupe,
    );

    if (estGroupe || uid.isEmpty) return avatar;

    // `select` : seule la pastille se reconstruit quand la présence change.
    final enLigne = context.select<PresenceService, bool>(
      (presence) => presence.stateOf(uid).isOnline,
    );

    if (!enLigne) return avatar;

    final c = OmniCouleurs.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 15,
            height: 15,
            decoration: BoxDecoration(
              color: OmniPalette.succes,
              shape: BoxShape.circle,
              border: Border.all(color: c.fond, width: 2.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _LigneConversation extends StatelessWidget {
  const _LigneConversation({required this.conversation, required this.onTap});

  final ConversationModel conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    final nonLu = conversation.unreadCount > 0;
    final apercu = conversation.lastMessage?.trim().isNotEmpty == true
        ? conversation.lastMessage!.trim()
        : 'Aucun message pour l’instant';

    // Identité d'origine : ligne plate pleine largeur, ondulation Material.
    if (!c.estNova) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          splashColor: c.accentDoux,
          highlightColor: c.accentDoux,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OmniEspace.l,
              vertical: 11,
            ),
            child: _corps(context, c, nonLu, apercu),
          ),
        ),
      );
    }

    // Chaque conversation est une carte posée sur un plan de profondeur.
    // Une conversation non lue monte d'un plan : fond plus clair, liseré
    // d'accent et halo. La hiérarchie se lit sans lire le texte.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OmniEspace.m,
        OmniEspace.xs + 1,
        OmniEspace.m,
        OmniEspace.xs + 1,
      ),
      child: OmniCarte(
        plan: nonLu ? c.planEleve : c.planCarte,
        accentuee: nonLu,
        borderRadius: BorderRadius.circular(OmniRayon.l),
        padding: const EdgeInsets.symmetric(
          horizontal: OmniEspace.m,
          vertical: OmniEspace.m,
        ),
        onTap: onTap,
        child: _corps(context, c, nonLu, apercu),
      ),
    );
  }

  /// Corps de la ligne, partagé par les deux contenants : la variante ne
  /// change que l'enveloppe, jamais le contenu ni les données affichées.
  Widget _corps(
    BuildContext context,
    OmniCouleurs c,
    bool nonLu,
    String apercu,
  ) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      _AvatarAvecPresence(
        imageUrl: conversation.otherUserPhotoUrl,
        nom: conversation.displayName,
        uid: conversation.otherUserId,
        estGroupe: conversation.isGroup,
      ),
      const SizedBox(width: OmniEspace.m),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    conversation.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OmniTypo.corpsGras.copyWith(
                      color: c.texte,
                      fontWeight: nonLu ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: OmniEspace.s),
                Text(
                  _formatHorodatage(conversation.lastMessageTime),
                  style: OmniTypo.micro.copyWith(
                    color: nonLu ? c.accent : c.texteEstompe,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                Icon(
                  _iconeCanal(conversation.channel),
                  size: 13,
                  color: nonLu ? c.accent : c.texteEstompe,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    apercu,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OmniTypo.secondaire.copyWith(
                      color: nonLu ? c.texte : c.texteSecondaire,
                      fontWeight: nonLu ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ),
                if (nonLu) ...[
                  const SizedBox(width: OmniEspace.s),
                  Container(
                    constraints: const BoxConstraints(minWidth: 22),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: OmniRayon.pill,
                    ),
                    child: Text(
                      conversation.unreadCount > 99
                          ? '99+'
                          : '${conversation.unreadCount}',
                      textAlign: TextAlign.center,
                      style: OmniTypo.micro.copyWith(
                        color: c.surAccent,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ],
  );

  /// Icône du canal d'origine du dernier message (donnée réelle du backend).
  IconData _iconeCanal(String canal) {
    switch (canal.toLowerCase()) {
      case 'sms':
        return Icons.sms_rounded;
      case 'whatsapp':
        return Icons.chat_rounded;
      case 'email':
        return Icons.mail_rounded;
      default:
        return Icons.forum_rounded;
    }
  }

  /// « 14:32 » aujourd'hui, « Hier », le jour de la semaine, puis la date.
  String _formatHorodatage(DateTime? date) {
    if (date == null) return '';
    final maintenant = DateTime.now();
    final aujourdhui = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );
    final jourMessage = DateTime(date.year, date.month, date.day);
    final ecart = aujourdhui.difference(jourMessage).inDays;

    if (ecart == 0) {
      final h = date.hour.toString().padLeft(2, '0');
      final m = date.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }
    if (ecart == 1) return 'Hier';
    if (ecart < 7) {
      const jours = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
      return jours[date.weekday - 1];
    }
    final j = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$j/$m/${date.year.toString().substring(2)}';
  }
}

// ─── Chargement : squelette shimmer léger ──────────────────────────────────
class _ChargementListe extends StatelessWidget {
  const _ChargementListe();

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    return ListView.builder(
      padding: const EdgeInsets.only(top: OmniEspace.s),
      itemCount: 7,
      itemBuilder: (context, index) => _LigneSquelette(
        couleurBase: c.surfaceVariante,
        couleurBrillance: c.contour.withValues(alpha: 0.5),
        delai: index * 90,
      ),
    );
  }
}

class _LigneSquelette extends StatefulWidget {
  const _LigneSquelette({
    required this.couleurBase,
    required this.couleurBrillance,
    required this.delai,
  });

  final Color couleurBase;
  final Color couleurBrillance;
  final int delai;

  @override
  State<_LigneSquelette> createState() => _LigneSqueletteState();
}

class _LigneSqueletteState extends State<_LigneSquelette>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controleur = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = Tween<double>(
      begin: 0.35,
      end: 1,
    ).animate(CurvedAnimation(parent: _controleur, curve: Curves.easeInOut));
    Future<void>.delayed(Duration(milliseconds: widget.delai), () {
      if (mounted) _controleur.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OmniEspace.l,
        vertical: 11,
      ),
      child: Row(
        children: [
          FadeTransition(
            opacity: _animation,
            child: CircleAvatar(
              radius: 28,
              backgroundColor: widget.couleurBase,
            ),
          ),
          const SizedBox(width: OmniEspace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FadeTransition(
                  opacity: _animation,
                  child: Container(
                    height: 13,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: widget.couleurBase,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                FadeTransition(
                  opacity: _animation,
                  child: Container(
                    height: 11,
                    width: MediaQuery.of(context).size.width * 0.55,
                    decoration: BoxDecoration(
                      color: widget.couleurBrillance,
                      borderRadius: BorderRadius.circular(4),
                    ),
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

// ─── Aucun résultat de recherche ───────────────────────────────────────────
class _AucunResultat extends StatelessWidget {
  const _AucunResultat({required this.filtre});

  final String filtre;

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(OmniEspace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 52, color: c.texteEstompe),
            const SizedBox(height: OmniEspace.l),
            Text(
              OmniEtats.aucunResultat,
              style: OmniTypo.sousTitre.copyWith(color: c.texte),
            ),
            const SizedBox(height: OmniEspace.s),
            Text(
              'Aucune conversation ne contient « $filtre ».',
              textAlign: TextAlign.center,
              style: OmniTypo.secondaire.copyWith(color: c.texteSecondaire),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── État vide ─────────────────────────────────────────────────────────────
class _VideListe extends StatelessWidget {
  const _VideListe({required this.onRafraichir});

  final Future<void> Function() onRafraichir;

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(OmniEspace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: c.accentDoux,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.forum_rounded, size: 44, color: c.accent),
            ),
            const SizedBox(height: OmniEspace.xl),
            Text(
              'Aucune conversation',
              style: OmniTypo.sousTitre.copyWith(color: c.texte),
            ),
            const SizedBox(height: OmniEspace.s),
            Text(
              'Vos échanges apparaîtront ici dès qu’un message '
              'sera envoyé ou reçu.',
              textAlign: TextAlign.center,
              style: OmniTypo.secondaire.copyWith(color: c.texteSecondaire),
            ),
            const SizedBox(height: OmniEspace.xxl),
            OutlinedButton.icon(
              onPressed: onRafraichir,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Actualiser'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Erreur ────────────────────────────────────────────────────────────────
class _ErreurListe extends StatelessWidget {
  const _ErreurListe({required this.message, required this.onReessayer});

  final String message;
  final Future<void> Function() onReessayer;

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(OmniEspace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: OmniPalette.erreur.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 44,
                color: OmniPalette.erreur,
              ),
            ),
            const SizedBox(height: OmniEspace.xl),
            Text(
              'Impossible de charger les conversations',
              textAlign: TextAlign.center,
              style: OmniTypo.sousTitre.copyWith(color: c.texte),
            ),
            const SizedBox(height: OmniEspace.s),
            Text(
              message,
              textAlign: TextAlign.center,
              style: OmniTypo.secondaire.copyWith(color: c.texteSecondaire),
            ),
            const SizedBox(height: OmniEspace.xxl),
            FilledButton.icon(
              onPressed: onReessayer,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text(OmniEtats.reessayer),
            ),
          ],
        ),
      ),
    );
  }
}
