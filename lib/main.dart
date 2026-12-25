import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'core/models/user_profile.dart';
import 'core/theme/gmi_theme.dart';
import 'features/admin/data/admin_repository.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/login_page.dart';
import 'features/despesas/data/despesas_repository.dart';
import 'features/financeiro/data/financeiro_repository.dart';
import 'features/frota/data/frota_repository.dart';
import 'features/licitacoes/data/licitacoes_repository.dart';
import 'features/normativos/data/normativos_repository.dart';
import 'features/rh/data/servidores_repository.dart';
import 'features/shell/presentation/gmi_shell.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const GmiApp());
}

class GmiApp extends StatefulWidget {
  const GmiApp({super.key});

  @override
  State<GmiApp> createState() => _GmiAppState();
}

class _GmiAppState extends State<GmiApp> {
  final _themeController = ThemeController();
  late final AuthRepository _authRepository;
  late final LicitacoesRepository _licitacoesRepository;
  late final AdminRepository _adminRepository;
  late final DespesasRepository _despesasRepository;
  late final NormativosRepository _normativosRepository;
  late final ServidoresRepository _servidoresRepository;
  late final FinanceiroRepository _financeiroRepository;
  late final FrotaRepository _frotaRepository;

  @override
  void initState() {
    super.initState();
    _authRepository = AuthRepository();
    _licitacoesRepository = LicitacoesRepository();
    _adminRepository = AdminRepository();
    _despesasRepository = DespesasRepository();
    _normativosRepository = NormativosRepository();
    _servidoresRepository = ServidoresRepository();
    _financeiroRepository = FinanceiroRepository();
    _frotaRepository = FrotaRepository();
  }

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'GMI — Gestão Municipal Integrada',
          debugShowCheckedModeBanner: false,
          theme: GmiTheme.light,
          darkTheme: GmiTheme.dark,
          themeMode: _themeController.themeMode,
          home: _AuthGate(
            authRepository: _authRepository,
            licitacoesRepository: _licitacoesRepository,
            adminRepository: _adminRepository,
            despesasRepository: _despesasRepository,
            normativosRepository: _normativosRepository,
            servidoresRepository: _servidoresRepository,
            financeiroRepository: _financeiroRepository,
            frotaRepository: _frotaRepository,
            themeController: _themeController,
          ),
        );
      },
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate({
    required this.authRepository,
    required this.licitacoesRepository,
    required this.adminRepository,
    required this.despesasRepository,
    required this.normativosRepository,
    required this.servidoresRepository,
    required this.financeiroRepository,
    required this.frotaRepository,
    required this.themeController,
  });

  final AuthRepository authRepository;
  final LicitacoesRepository licitacoesRepository;
  final AdminRepository adminRepository;
  final DespesasRepository despesasRepository;
  final NormativosRepository normativosRepository;
  final ServidoresRepository servidoresRepository;
  final FinanceiroRepository financeiroRepository;
  final FrotaRepository frotaRepository;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authRepository.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final firebaseUser = authSnapshot.data;
        if (firebaseUser == null) {
          return LoginPage(
            authRepository: authRepository,
            themeController: themeController,
          );
        }

        return StreamBuilder<UserProfile?>(
          stream: authRepository.watchUserProfile(firebaseUser.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Erro ao carregar perfil: ${profileSnapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: authRepository.signOut,
                          child: const Text('Sair'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final profile = profileSnapshot.data;
            if (profile == null) {
              return FutureBuilder<void>(
                future: authRepository.ensureProfileExists(firebaseUser),
                builder: (context, ensureSnap) {
                  if (ensureSnap.hasError) {
                    return Scaffold(
                      body: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Não foi possível criar o perfil no Firestore: ${ensureSnap.error}',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              OutlinedButton(
                                onPressed: authRepository.signOut,
                                child: const Text('Sair'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                },
              );
            }

            if (!profile.isAuthorizedStaff) {
              return PendingApprovalPage(
                profile: profile,
                onSignOut: authRepository.signOut,
              );
            }

            return GmiShell(
              currentUser: profile,
              themeController: themeController,
              licitacoesRepository: licitacoesRepository,
              adminRepository: adminRepository,
              despesasRepository: despesasRepository,
              normativosRepository: normativosRepository,
              servidoresRepository: servidoresRepository,
              financeiroRepository: financeiroRepository,
              frotaRepository: frotaRepository,
              onSignOut: authRepository.signOut,
            );
          },
        );
      },
    );
  }
}
