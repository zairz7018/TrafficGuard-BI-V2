// =============================================================================
// superset_dashboard.dart  (Flutter WEB uniquement)
// -----------------------------------------------------------------------------
// Emplacement :
//   lib/features/dashboard/presentation/screens/superset_dashboard.dart
//
// Fournit DEUX widgets :
//   - SupersetDashboardView : juste l'iframe (à insérer dans une page existante)
//   - SupersetDashboard     : écran plein écran (Scaffold + AppBar)
//
// L'iframe pointe vers web/superset_embed.html, qui contient toute la logique
// Superset (SDK + guest token). Flutter ne fait qu'afficher l'iframe.
//
// NOTE : importe dart:html -> valable pour Flutter WEB seulement.
// =============================================================================

import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';

/// Vue réutilisable : uniquement l'iframe, sans Scaffold.
/// À placer dans un SizedBox (hauteur fixe) si vous l'insérez dans une page
/// qui défile (SingleChildScrollView).
class SupersetDashboardView extends StatefulWidget {
  const SupersetDashboardView({super.key});

  @override
  State<SupersetDashboardView> createState() => _SupersetDashboardViewState();
}

class _SupersetDashboardViewState extends State<SupersetDashboardView> {
  static const String _viewType = 'superset-iframe-view';
  static bool _registered = false;

  @override
  void initState() {
    super.initState();
    if (!_registered) {
      _registered = true;
      ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
        final iframe = html.IFrameElement()
          ..src = 'superset_embed.html' // servi depuis le dossier web/
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.border = 'none';
        return iframe;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return const HtmlElementView(viewType: _viewType);
  }
}

/// Écran plein écran, si vous voulez afficher le dashboard seul.
class SupersetDashboard extends StatelessWidget {
  const SupersetDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: const SupersetDashboardView(),
    );
  }
}