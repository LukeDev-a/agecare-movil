import 'package:flutter/material.dart';
import '../../../core/config/app_config.dart';

/// Ejemplos visuales estables por ficha; no son mediciones ni se guardan en la API.
({int heartRate, int oxygen, String temperature}) simulatedVitalsFor(
    String patientId) {
  final seed = patientId.codeUnits
      .fold<int>(0, (value, unit) => (value * 31 + unit) % 100003);
  return (
    heartRate: 70 + seed % 9,
    oxygen: 97 + seed % 2,
    temperature:
        (36.4 + (seed % 4) / 10).toStringAsFixed(1).replaceAll('.', ',')
  );
}

class SimulatedVitalsCard extends StatelessWidget {
  const SimulatedVitalsCard(
      {super.key, required this.patientId, required this.patientName});
  final String patientId;
  final String patientName;

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.useMocks) return const SizedBox.shrink();
    final values = simulatedVitalsFor(patientId);
    final colors = Theme.of(context).colorScheme;
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      const Text('Últimos vitales',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      TextButton(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => SimulatedHealthScreen(
                                      patientId: patientId,
                                      patientName: patientName))),
                          child: const Text('Ver salud')),
                    ]),
                _SimulationLabel(color: colors.primary),
                const SizedBox(height: 12),
                Text('$patientName · Lecturas de ejemplo',
                    style: TextStyle(color: colors.onSurfaceVariant)),
                const SizedBox(height: 14),
                _SummaryRow(
                    icon: Icons.favorite_rounded,
                    label: 'Ritmo cardíaco',
                    value: '${values.heartRate} lpm'),
                const Divider(height: 20),
                _SummaryRow(
                    icon: Icons.air_rounded,
                    label: 'Oxígeno en sangre',
                    value: '${values.oxygen} %'),
                const Divider(height: 20),
                _SummaryRow(
                    icon: Icons.thermostat_outlined,
                    label: 'Temperatura',
                    value: '${values.temperature} °C'),
              ],
            )));
  }
}

class _SimulationLabel extends StatelessWidget {
  const _SimulationLabel({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.science_outlined, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
            child: Text('Datos simulados',
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w600))),
      ]);
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(
      {required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
            child: Text(label,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant))),
        const SizedBox(width: 8),
        Text(value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ]);
}

class SimulatedHealthScreen extends StatelessWidget {
  const SimulatedHealthScreen(
      {super.key, required this.patientId, required this.patientName});
  final String patientId;
  final String patientName;
  @override
  Widget build(BuildContext context) {
    final values = simulatedVitalsFor(patientId);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
        appBar: AppBar(title: const Text('Salud')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(patientName, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            _SimulationLabel(color: colors.primary),
            const SizedBox(height: 20),
            const Text('Signos vitales',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth < 600
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 24) / 3;
              return Wrap(spacing: 12, runSpacing: 12, children: [
                _Reading(
                    width: width,
                    icon: Icons.favorite_rounded,
                    label: 'Ritmo cardíaco',
                    value: '${values.heartRate} lpm'),
                _Reading(
                    width: width,
                    icon: Icons.air_rounded,
                    label: 'Oxígeno en sangre',
                    value: '${values.oxygen} %'),
                _Reading(
                    width: width,
                    icon: Icons.thermostat_outlined,
                    label: 'Temperatura',
                    value: '${values.temperature} °C'),
              ]);
            }),
            const SizedBox(height: 20),
            Text(
                'Ejemplo para la presentación. No proviene de un dispositivo ni representa el estado de salud de esta persona.',
                style: TextStyle(color: colors.onSurfaceVariant)),
          ],
        ));
  }
}

class _Reading extends StatelessWidget {
  const _Reading(
      {required this.width,
      required this.icon,
      required this.label,
      required this.value});
  final double width;
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.outlineVariant)),
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: colors.primary),
                  const SizedBox(height: 10),
                  Text(value,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(label),
                ],
              )),
        ));
  }
}
