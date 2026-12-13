import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_scanner/utils/app_colors.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  late final Future<String> _policyFuture;

  @override
  void initState() {
    super.initState();
    _policyFuture = rootBundle.loadString('privacypolicy.txt');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: FutureBuilder<String>(
        future: _policyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load privacy policy.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textLight,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ),
            );
          }

          final policy = snapshot.data?.trimRight() ?? '';
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.divider),
              ),
              child: SelectableText(
                policy,
                style: TextStyle(
                  color: colors.textDark,
                  fontSize: 13,
                  height: 1.6,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
