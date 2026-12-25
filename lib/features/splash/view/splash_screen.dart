import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../utils/data_global.dart';

const _paper = Color(0xFFF8F5EB);
const _ink = Color(0xFF163F38);

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _paper,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CustomPaint(
                            size: Size(82, 76),
                            painter: _FoldedMark(),
                          ),
                          Obx(() {
                            final name = AppDataGlobal.appName.value;
                            if (name.isEmpty) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 22),
                              child: Text(
                                name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Georgia',
                                  fontFamilyFallback: ['serif'],
                                  fontSize: 40,
                                  height: 1.1,
                                  letterSpacing: -1.4,
                                  color: _ink,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
                Obx(() {
                  final version = AppDataGlobal.version.value;
                  return Text(
                    version.isEmpty ? '' : 'v$version',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF536861),
                      fontSize: 13,
                      letterSpacing: 0.8,
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoldedMark extends CustomPainter {
  const _FoldedMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 82, size.height / 76);
    final fold = Path()
      ..moveTo(4, 28)
      ..lineTo(41, 6)
      ..lineTo(78, 28)
      ..lineTo(41, 50)
      ..close();
    final edge = Path()
      ..moveTo(4, 36)
      ..lineTo(41, 58)
      ..lineTo(78, 36)
      ..lineTo(78, 49)
      ..lineTo(41, 71)
      ..lineTo(4, 49)
      ..close();
    canvas.drawPath(fold, Paint()..color = _ink);
    canvas.drawPath(edge, Paint()..color = const Color(0xFF508171));
  }

  @override
  bool shouldRepaint(_FoldedMark oldDelegate) => false;
}
