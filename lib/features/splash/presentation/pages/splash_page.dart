import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/core/router/app_routes.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/utils/toast_utils.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthCubit>().checkAuthStatus();
    });
  }

  void _onAuthState(BuildContext context, AuthState state) {
    if (state is AuthAuthenticated) {
      FlutterNativeSplash.remove();
      context.go(AppRoutes.home);
    } else if (state is AuthUnauthenticated) {
      FlutterNativeSplash.remove();
      context.go(AppRoutes.login);
    } else if (state is AuthError) {
      FlutterNativeSplash.remove();
      ToastUtils.showError(state.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: BlocListener<AuthCubit, AuthState>(
        listener: _onAuthState,
        child: const Scaffold(backgroundColor: WColors.white),
      ),
    );
  }
}
