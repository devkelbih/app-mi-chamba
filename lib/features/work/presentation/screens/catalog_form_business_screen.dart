import 'package:flutter/material.dart';
import 'package:mi_semana/features/work/domain/entities/constants/work_constants.dart';
import 'package:mi_semana/features/work/domain/entities/negocio.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/catalog_work_viewmodel.dart';
import 'package:provider/provider.dart';

class CatalogFormBusinessScreen extends StatefulWidget {
  final Negocio? negocio;

  const CatalogFormBusinessScreen({super.key, this.negocio});

  @override
  State<CatalogFormBusinessScreen> createState() =>
      _CatalogFormBusinessScreenState();
}

class _CatalogFormBusinessScreenState extends State<CatalogFormBusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nombreController;
  late int _colorId;
  late int _iconoId;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _nombreController = TextEditingController(
      text: widget.negocio?.nombre ?? '',
    );
    _colorId = widget.negocio?.color ?? 1;
    _iconoId = widget.negocio?.icono ?? 1;
  }

  @override
  void dispose() {
    _nombreController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false) || _guardando) return;

    setState(() => _guardando = true);

    final vm = context.read<CatalogWorkViewmodel>();
    final nombre = _nombreController.text.trim();
    final esEdicion = widget.negocio != null;

    bool success = false;
    try {
      if (esEdicion) {
        success = await vm.actualizarNegocio(
          widget.negocio!.copyWith(
            nombre: nombre,
            color: _colorId,
            icono: _iconoId,
          ),
        );
      } else {
        final creado = await vm.agregarNegocio(
          Negocio(
            nombre: nombre,
            color: _colorId,
            icono: _iconoId,
          ),
        );
        success = creado != null;
      }

      if (!mounted) return;
      if (success) {
        Navigator.pop(context, true);
      }
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final esEdicion = widget.negocio != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          esEdicion ? 'Editar Negocio' : 'Agregar Negocio',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20),
            ),
            margin: const EdgeInsets.all(8),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withAlpha(20),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(context).primaryColor.withAlpha(70),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            size: 18,
                            color: Theme.of(context).primaryColor,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Usa un negocio o lugar para agrupar trabajos que cobras juntos cada semana (por ejemplo: Panadería, Taller, Obra Norte o Cachuelos).',
                              style: TextStyle(fontSize: 12.5, height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nombreController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del negocio o lugar',
                        hintText: 'Ej. Panadería San José, Taller, Cachuelos',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Ingresa el nombre del negocio';
                        }
                        if (v.trim().length < 2) {
                          return 'Debe tener al menos 2 caracteres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Selecciona un color:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: WorkConstants.coloresMap.entries.map((e) {
                        final color = e.value['color'] as Color;
                        final isSelected = _colorId == e.key;
                        return ChoiceChip(
                          label: Text(
                            e.value['nombre'] as String,
                            style: const TextStyle(color: Colors.white),
                          ),
                          selectedColor: color,
                          backgroundColor: color.withAlpha(200),
                          selected: isSelected,
                          checkmarkColor: Colors.white,
                          side: BorderSide(
                            color: isSelected
                                ? Colors.black
                                : Colors.transparent,
                            width: 2,
                          ),
                          onSelected: (_) => setState(() => _colorId = e.key),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Selecciona un icono:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: WorkConstants.iconosMap.entries.map((e) {
                        final icono = e.value['icono'] as IconData;
                        final isSelected = _iconoId == e.key;
                        return ChoiceChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icono, color: Colors.white, size: 18),
                              const SizedBox(width: 4),
                              Text(
                                e.value['nombre'] as String,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                          selectedColor: Colors.green,
                          backgroundColor: Colors.grey.shade800,
                          selected: isSelected,
                          checkmarkColor: Colors.white,
                          side: BorderSide(
                            color: isSelected
                                ? Colors.black
                                : Colors.transparent,
                            width: 2,
                          ),
                          onSelected: (_) => setState(() => _iconoId = e.key),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _guardando ? null : _guardar,
                        child: Text(
                          esEdicion ? 'ACTUALIZAR' : 'AGREGAR',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
