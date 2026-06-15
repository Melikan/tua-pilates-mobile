import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/screens/admin_dashboard_screen.dart';
import 'package:tua_pilates_mobil/screens/auth_screen.dart';
import 'package:tua_pilates_mobil/screens/dashboard_screen.dart';
import 'package:tua_pilates_mobil/screens/instructor_dashboard_screen.dart';
import 'package:tua_pilates_mobil/services/user_service.dart';
import 'package:tua_pilates_mobil/services/auth_service.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseUser = Provider.of<User?>(context);
    final userService = UserService();

    if (firebaseUser == null) {
      return const AuthScreen();
    }

    return FutureBuilder<UserModel>(
      future: userService.getUserData(firebaseUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      "Hata: Kullanıcı verisi yüklenemedi.\n${snapshot.error}",
                      textAlign: TextAlign.center,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => AuthService().signOut(),
                    child: const Text("Çıkış Yap"),
                  )
                ],
              ),
            ),
          );
        }

        final userModel = snapshot.data!;

        if (userModel.isAdmin) {
          return const AdminDashboardScreen();
        } else if (userModel.role == 'instructor') {
          return InstructorDashboardScreen(instructor: userModel);
        } else {
          return DashboardScreen(userModel: userModel);
        }
      },
    );
  }
}
