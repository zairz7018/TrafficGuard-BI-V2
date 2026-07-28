import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../domain/providers/black_spots_provider.dart';
import '../../data/services/black_spots_api_service.dart';
import '../../data/models/black_spot_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/loading_widget.dart';

class CreateEditBlackSpotScreen extends ConsumerStatefulWidget {
  final String? id;
  const CreateEditBlackSpotScreen({super.key, this.id});

  @override
  ConsumerState<CreateEditBlackSpotScreen> createState() =>
      _CreateEditBlackSpotScreenState();
}

class _CreateEditBlackSpotScreenState
    extends ConsumerState<CreateEditBlackSpotScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  final _causeCtrl = TextEditingController();
  final _actionCtrl = TextEditingController();

  String _riskLevel = 'medium';
  String? _roadType;
  bool _isLoading = false;
  LatLng? _selectedPosition;
  GoogleMapController? _mapCtrl;

  bool get _isEdit => widget.id != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
    }
  }

  Future<void> _loadData() async {
    final spot = await ref
        .read(blackSpotsApiServiceProvider)
        .getBlackSpotById(widget.id!);
    _nameCtrl.text = spot.name;
    _descCtrl.text = spot.description ?? '';
    _addressCtrl.text = spot.address ?? '';
    _latCtrl.text = spot.latitude.toString();
    _lngCtrl.text = spot.longitude.toString();
    _causeCtrl.text = spot.causeDescription ?? '';
    _actionCtrl.text = spot.recommendedAction ?? '';
    setState(() {
      _riskLevel = spot.riskLevel;
      _roadType = spot.roadType;
      _selectedPosition = LatLng(spot.latitude, spot.longitude);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _addressCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _causeCtrl.dispose();
    _actionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final data = {
        'name': _nameCtrl.text.trim(),
        'risk_level': _riskLevel,
        'latitude': double.parse(_latCtrl.text),
        'longitude': double.parse(_lngCtrl.text),
        if (_descCtrl.text.isNotEmpty) 'description': _descCtrl.text.trim(),
        if (_addressCtrl.text.isNotEmpty) 'address': _addressCtrl.text.trim(),
        if (_roadType != null) 'road_type': _roadType,
        if (_causeCtrl.text.isNotEmpty)
          'cause_description': _causeCtrl.text.trim(),
        if (_actionCtrl.text.isNotEmpty)
          'recommended_action': _actionCtrl.text.trim(),
      };
      if (_isEdit) {
        await ref
            .read(blackSpotsApiServiceProvider)
            .updateBlackSpot(widget.id!, data);
        ref.invalidate(blackSpotDetailProvider(widget.id!));
      } else {
        await ref.read(blackSpotsApiServiceProvider).createBlackSpot(data);
      }
      ref.invalidate(blackSpotsListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                _isEdit ? 'Point noir mis à jour.' : 'Point noir créé.'),
          ),
        );
        context.go('/black-spots');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(e.toString()),
              backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Modifier point noir' : 'Nouveau point noir'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Map picker
              Text('Localisation',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 200,
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _selectedPosition ??
                          const LatLng(36.7372, 3.0868),
                      zoom: 10,
                    ),
                    onMapCreated: (ctrl) => _mapCtrl = ctrl,
                    markers: _selectedPosition != null
                        ? {
                            Marker(
                              markerId: const MarkerId('selected'),
                              position: _selectedPosition!,
                            )
                          }
                        : {},
                    onTap: (pos) {
                      setState(() {
                        _selectedPosition = pos;
                        _latCtrl.text = pos.latitude.toStringAsFixed(6);
                        _lngCtrl.text = pos.longitude.toStringAsFixed(6);
                      });
                    },
                    zoomControlsEnabled: false,
                    myLocationButtonEnabled: false,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Appuyez sur la carte pour sélectionner la position.',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Latitude',
                      hint: '36.7372',
                      controller: _latCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      validator: Validators.latitude,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      label: 'Longitude',
                      hint: '3.0868',
                      controller: _lngCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      validator: Validators.longitude,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Text('Informations',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Nom *',
                hint: 'Carrefour de l\'université',
                controller: _nameCtrl,
                validator: (v) => Validators.required(v, 'Le nom'),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Adresse',
                hint: 'Rue de la Liberté, Alger',
                controller: _addressCtrl,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Description',
                controller: _descCtrl,
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              Text('Niveau de risque',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'low',
                      label: Text('Faible'),
                      icon: Icon(Icons.arrow_downward_rounded, size: 14)),
                  ButtonSegment(
                      value: 'medium',
                      label: Text('Moyen'),
                      icon: Icon(Icons.remove_rounded, size: 14)),
                  ButtonSegment(
                      value: 'high',
                      label: Text('Élevé'),
                      icon: Icon(Icons.arrow_upward_rounded, size: 14)),
                ],
                selected: {_riskLevel},
                onSelectionChanged: (s) =>
                    setState(() => _riskLevel = s.first),
              ),
              const SizedBox(height: 16),

              Text('Type de route',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['Autoroute', 'Route nationale', 'Route de wilaya', 'Chemin communal', 'Rue urbaine'].map((t) {
                  final selected = _roadType == t;
                  return FilterChip(
                    label: Text(t),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _roadType = selected ? null : t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              AppTextField(
                label: 'Cause principale',
                controller: _causeCtrl,
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Action recommandée',
                controller: _actionCtrl,
                maxLines: 2,
              ),
              const SizedBox(height: 24),

              AppButton(
                label: _isEdit ? 'Enregistrer' : 'Créer le point noir',
                onPressed: _submit,
                isLoading: _isLoading,
                icon: _isEdit ? Icons.save_rounded : Icons.add_location_alt_rounded,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
