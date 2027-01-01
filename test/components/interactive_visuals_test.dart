import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_fluid_blob.dart';
import 'package:screenshot_brain/core/components/sb_interactive_fluid_mesh.dart';
import 'package:screenshot_brain/core/components/sb_interactive_globe_widget.dart';
import 'package:screenshot_brain/core/components/sb_interactive_grid.dart';
import 'package:screenshot_brain/core/components/sb_interactive_magnetic_particles.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for interactive visuals: fluid blob/mesh, magnetic particles,
/// globe markers and grid child semantics.
void main() {
  testWidgets('SbInteractiveFluidBlob renders and tolerates zero vertices', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbInteractiveFluidBlob(size: 180, vertexCount: 0)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveFluidMesh renders a pointer-reactive grid', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          height: 320,
          child: SbInteractiveFluidMesh(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(SbInteractiveFluidMesh));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveMagneticParticles renders with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          height: 320,
          child: SbInteractiveMagneticParticles(count: 40),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveMagneticParticles handles a zero count', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          height: 320,
          child: SbInteractiveMagneticParticles(count: 0),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveGlobeWidget renders with marker points', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          height: 320,
          child: SbInteractiveGlobeWidget(
            points: [Offset(0.4, 0.2)],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveGrid keeps its child semantics intact', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          height: 320,
          child: SbInteractiveGrid(child: Text('GRID CHILD')),
        ),
      ),
    );
    expect(find.text('GRID CHILD'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
