import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mi_semana/core/utils/validate_inputs.dart';
import 'package:mi_semana/features/work/domain/entities/constants/work_constants.dart';
import 'package:mi_semana/features/work/domain/entities/negocio.dart';
import 'package:provider/provider.dart';
import '../../domain/entities/trabajo_catalogo.dart';
import '../viewmodels/catalog_work_viewmodel.dart';

class CatalogFormWorkScreen extends StatefulWidget {
  final Trabajo? trabajo;
  const CatalogFormWorkScreen({super.key, this.trabajo});

  @override
  State<CatalogFormWorkScreen> createState() => _CatalogFormWorkScreenState();
}

class _CatalogFormWorkScreenState extends State<CatalogFormWorkScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nombreController;
  late TextEditingController pagoController;
  late int colorId;
  late int iconoId;
  int? negocioId;

  @override
  void initState() {
    super.initState();
    nombreController = TextEditingController(
      text: widget.trabajo?.nombre ?? '',
    );
    pagoController = TextEditingController(
      text: widget.trabajo?.pagoPredeterminado.toString() ?? '',
    );
    colorId = widget.trabajo?.color ?? 1;
    iconoId = widget.trabajo?.icono ?? 1;
    negocioId = widget.trabajo?.negocioId;
  }

  @override
  void dispose() {
    nombreController.dispose();
    pagoController.dispose();
    super.dispose();
  }

  Future<void> _mostrarDialogoNuevoNegocio() async {
    final nameCtrl = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();

    final nuevo = await showDialog<Negocio>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('Nuevo Negocio / Lugar'),
          content: Form(
            key: dialogFormKey,
            child: TextFormField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre del negocio',
                hintText: 'Ej. Panadería, Taller, Cachuelos',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Ingresa un nombre';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!dialogFormKey.currentState!.validate()) return;
                final vm = context.read<CatalogWorkViewmodel>();
                final created = await vm.agregarNegocio(
                  Negocio(nombre: nameCtrl.text.trim()),
                );
                if (dialogCtx.mounted) {
                  Navigator.pop(dialogCtx, created);
                }
              },
              child: const Text('Crear'),
            ),
          ],
        );
      },
    );

    if (nuevo != null && mounted) {
      setState(() {
        negocioId = nuevo.id;
      });
    }
  }

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final viewModel = context.read<CatalogWorkViewmodel>();

    final nombre = nombreController.text.trim();
    final pago = double.tryParse(pagoController.text.trim()) ?? 0;

    final trabajoAOperar = Trabajo(
      id: widget.trabajo?.id,
      nombre: nombre,
      pagoPredeterminado: pago,
      color: colorId,
      icono: iconoId,
      negocioId: negocioId,
    );

    try {
      final bool success = widget.trabajo == null
          ? await viewModel.agregarTrabajo(trabajoAOperar)
          : await viewModel.actualizarTrabajo(trabajoAOperar);

      if (!mounted) return;

      if (success) {
        Navigator.pop(context, true);
      }
    } finally {}
  }

  @override
  Widget build(BuildContext context) {
    final esEdicion = widget.trabajo != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          esEdicion ? "Editar Trabajo" : "Agregar Trabajo",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20),
            ),
            margin: EdgeInsets.all(8),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: nombreController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del trabajo',
                      ),
                      validator: (value) => ValidateInputs.validateIsEmpty(
                        value,
                        'Nombre del trabajo',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: pagoController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d*'),
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Pago predeterminado',
                      ),
                      validator: (value) {
                        final error = ValidateInputs.validateIsEmpty(
                          value,
                          'Pago predeterminado',
                        );
                        if (error != null) return error;
                        final parsed = double.tryParse(value!);
                        if (parsed == null || parsed <= 0) {
                          return 'El pago debe ser un número mayor a 0.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Negocio / Empleador (Opcional):",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Consumer<CatalogWorkViewmodel>(
                      builder: (_, vm, _) {
                        final negocios = vm.negocios;
                        final tieneValido =
                            negocioId == null || negocios.any((n) => n.id == negocioId);
                        final selectedValue = tieneValido ? negocioId : null;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DropdownButtonFormField<int?>(
                              key: ValueKey(selectedValue),
                              initialValue: selectedValue,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.business_outlined),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('Sin negocio / General'),
                                ),
                                ...negocios.map(
                                  (n) => DropdownMenuItem<int?>(
                                    value: n.id,
                                    child: Text(n.nombre),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() => negocioId = val);
                              },
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _mostrarDialogoNuevoNegocio,
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text(
                                  'Crear nuevo negocio',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "Selecciona un color:",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: WorkConstants.coloresMap.entries.map((e) {
                        final color = e.value['color'] as Color;
                        final isSelected = colorId == e.key;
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
                          onSelected: (_) => setState(() => colorId = e.key),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "Selecciona un icono:",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: WorkConstants.iconosMap.entries.map((e) {
                        final icono = e.value['icono'] as IconData;
                        final isSelected = iconoId == e.key;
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
                          onSelected: (_) => setState(() => iconoId = e.key),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _guardar,
                        child: Text(
                          esEdicion ? "ACTUALIZAR" : "AGREGAR",
                          style: TextStyle(fontWeight: FontWeight.bold),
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
