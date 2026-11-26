import 'package:flutter/material.dart';

import 'screens/job_board_screen.dart';
import 'services/api_client.dart';
import 'services/auth_state.dart';
import 'utils/route_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final apiClient = ApiClient(baseUrl: AuthState.defaultBaseUrl());
  final authState = AuthState(apiClient: apiClient);
  await authState.init();

  runApp(BachecaLavoroApp(authState: authState));
}

class BachecaLavoroApp extends StatelessWidget {
  final AuthState authState;

  const BachecaLavoroApp({super.key, required this.authState});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bacheca Annunci Lavoro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      navigatorObservers: [routeObserver],
      home: JobBoardScreen(authState: authState),
    );
  }
}
