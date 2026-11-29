import 'package:flutter/material.dart';
import 'package:mi_semana/core/ui/toast/app_toast.dart';
import 'package:mi_semana/core/ui/widgets/confirm_delete_dialog.dart';
import 'package:mi_semana/features/work/domain/entities/constants/work_constants.dart';
import 'package:mi_semana/features/work/domain/entities/negocio.dart';
import 'package:mi_semana/features/work/presentation/screens/catalog_form_business_screen.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/catalog_work_viewmodel.dart';
import 'package:provider/provider.dart';

class CatalogBusinessScreen extends StatefulWidget {
  const CatalogBusinessScreen({super.key});

  @override
  State<CatalogBusinessScreen> createState() => _CatalogBusinessScreenState();
}

class _CatalogBusinessScreenState extends State<CatalogBusinessScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<CatalogWorkViewmodel>();
      if (vm.negocios.isEmpty) {
        vm.cargarNegocios();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final viewModel = context.watch<CatalogWorkViewmodel>();
    final uiMessage = viewModel.uiMessage;

    if (uiMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        AppToast.show(
          context,
          message: uiMessage.text,
          isSuccess: uiMessage.success,
        );

        viewModel.clearUiMessage();
      });
    }
  }

  void _navigateToForm(BuildContext context, {Negocio? negocio}) {
    final viewModel = context.read<CatalogWorkViewmodel>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: viewModel,
          child: CatalogFormBusinessScreen(negocio: negocio),
        ),
      ),
    );
  }

  void _confirmarEliminar(int id, String nombre) {
    final viewModel = context.read<CatalogWorkViewmodel>();
    final isDeleting = ValueNotifier<bool>(false);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return ConfirmDeleteDialog(
          itemName: 'el negocio "$nombre" (los trabajos asignados quedarán sin negocio)',
          isLoading: isDeleting,
          onConfirm: () async {
            isDeleting.value = true;
            await viewModel.eliminarNegocio(id);
            isDeleting.value = false;
            if (!dialogContext.mounted) return;
            Navigator.pop(dialogContext);
          },
        );
      },
    ).then((_) => isDeleting.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CatalogWorkViewmodel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Negocios'),
        centerTitle: true,
      ),
      body: _buildContent(viewModel),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
    );
  }

  Widget _buildContent(CatalogWorkViewmodel viewModel) {
    final negocios = viewModel.negocios;

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          12,
          12,
          12,
          80 + MediaQuery.of(context).viewPadding.bottom,
        ),
        children: [
          _buildInfoBanner(context),
          const SizedBox(height: 12),
          if (negocios.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
              child: Column(
                children: [
                  Icon(
                    Icons.business_outlined,
                    size: 56,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Aún no has registrado ningún negocio.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Toca "Agregar" para crear negocios como "Panadería", "Taller", "Obra" o "Cachuelos" y separar tus cobros semanales.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          else
            ...negocios.map((neg) {
              final color =
                  WorkConstants.coloresMap[neg.color]?['color'] as Color? ??
                  Theme.of(context).primaryColor;
              final icon =
                  WorkConstants.iconosMap[neg.icono]?['icono'] as IconData? ??
                  Icons.business;
              final trabajosAsignados = viewModel.trabajos
                  .where((t) => t.negocioId == neg.id)
                  .length;

              return _BusinessItemCard(
                negocio: neg,
                color: color,
                icon: icon,
                trabajosAsignados: trabajosAsignados,
                onEdit: () => _navigateToForm(context, negocio: neg),
                onDelete: () => _confirmarEliminar(neg.id!, neg.nombre),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildInfoBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withAlpha(20),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).primaryColor.withAlpha(70),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 20,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Los negocios o lugares (ej. Panadería, Taller, Cachuelos) son opcionales. Si asignas un negocio a tus trabajos, en el resumen semanal verás cuánto cobrarte a cada uno por separado.',
              style: TextStyle(fontSize: 12.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _BusinessItemCard extends StatelessWidget {
  final Negocio negocio;
  final Color color;
  final IconData icon;
  final int trabajosAsignados;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BusinessItemCard({
    required this.negocio,
    required this.color,
    required this.icon,
    required this.trabajosAsignados,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final textoTrabajos = trabajosAsignados == 0
        ? 'Sin trabajos asignados'
        : trabajosAsignados == 1
            ? '1 trabajo asignado'
            : '$trabajosAsignados trabajos asignados';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withAlpha(50),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      negocio.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      textoTrabajos,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Editar'),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete, size: 18),
                label: const Text('Eliminar'),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
