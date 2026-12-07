import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'domain.dart';
import 'repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BootstrapApp());
}

class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});

  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<BootstrapApp> {
  late Future<(Profile?, List<Measurement>)> _load = AppRepository.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Profile?, List<Measurement>)>(
      future: _load,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final (profile, records) = snapshot.requireData;
          return BodyFatApp(initialProfile: profile, initialRecords: records);
        }
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Fitness Log',
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF287D72),
            ),
          ),
          home: Scaffold(
            body: Center(
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48),
                        const SizedBox(height: 12),
                        const Text('無法載入本機資料。'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () =>
                              setState(() => _load = AppRepository.load()),
                          child: const Text('重試'),
                        ),
                      ],
                    )
                  : const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('載入本機資料…'),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
