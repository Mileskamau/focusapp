import 'package:flutter/material.dart';
import 'package:focus/screens/dashboard/dashboard_screen.dart'; // adjust import

// ------------------------------
// Main Login Screen Widget
// ------------------------------
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool rememberMe = false;
  bool _isLoading = false;
  String? _errorMessage;

  String? selectedOutlet;
  String? selectedCashier;
  final List<String> outlets = ['PAPA PILLAYR'];
  final List<String> counter = ['PPS COUNTER 1'];
  final List<String> counter2 = ['Cashier 1', 'Cashier 2'];

  Future<void> handleLogin() async {
    if (usernameController.text.isEmpty) {
      _showSnackBar('Please enter username');
      return;
    }
    if (passwordController.text.isEmpty) {
      _showSnackBar('Please enter password');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

      // Simulate network request
      await Future.delayed(const Duration(seconds: 1));

      // Demo authentication: accept any non-empty credentials
      // Replace with real API call
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/main');
      }

    setState(() {
      _isLoading = false;
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                        // ---------- Logo (your image) ----------
                        Center(
                          child: Image.asset(
                            'assets/logo2-removebg-preview.png',
                            height: 120,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 48),
                        // ---------- Welcome Text ----------
                        const CustomWelcomeSection(),
                        const SizedBox(height: 32),
                        // ---------- Username Field ----------
                        CustomTextField(
                          controller: usernameController,
                          hintText: 'Username',
                          icon: Icons.person_outline,
                          isPassword: false,
                        ),
                        const SizedBox(height: 16),
                        // ---------- Password Field ----------
                        CustomTextField(
                          controller: passwordController,
                          hintText: 'Password',
                          icon: Icons.lock_outline,
                          isPassword: true,
                        ),
                        const SizedBox(height: 16),
                        // ---------- Outlet Dropdown (optional) ----------
                        CustomOptionalDropdown(
                          hint: 'Outlet',
                          value: selectedOutlet,
                          items: outlets,
                          onChanged: (value) {
                            setState(() => selectedOutlet = value);
                          },
                          icon: Icons.store_outlined,
                        ),
                        const SizedBox(height: 16),
                        // ---------- Cashier Dropdown (optional) ----------
                        CustomOptionalDropdown(
                          hint: 'Counter',
                          value: selectedCashier,
                          items: counter,
                          onChanged: (value) {
                            setState(() => selectedCashier = value);
                          },
                          icon: Icons.person_outline,
                        ),
                        const SizedBox(height: 16),
                        // ---------- Remember Me & Forgot Password ----------
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            
                            CustomTextButton(
                              onPressed: () {
                                // TODO: implement forgot password
                              },
                              label: '',
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        // ---------- Login Button ----------
                        CustomLoginButton(
                          onPressed: _isLoading ? () {} : handleLogin,
                        ),
                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        if (_errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Center(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(color: Colors.redAccent),
                              ),
                            ),
                          ),
                        const SizedBox(height: 32),
                        const Spacer(),
                        // ---------- Footer (version info) ----------
                        const CustomFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ------------------------------
// Reusable UI Components
// ------------------------------

class CustomWelcomeSection extends StatelessWidget {
  const CustomWelcomeSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome Back!',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Login to your account',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
        ),
      ],
    );
  }
}

class CustomOptionalDropdown extends StatelessWidget {
  final String hint;
  final String? value;
  final List<String> items;
  final Function(String?) onChanged;
  final IconData icon;

  const CustomOptionalDropdown({
    super.key,
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: value,
          isExpanded: true,
          icon: Icon(icon, color: Colors.grey.shade600),
          hint: Text(hint, style: TextStyle(color: Colors.grey.shade600)),
          items: [null, ...items].map((item) {
            return DropdownMenuItem<String?>(
              value: item,
              child: Text(item ?? hint, style: const TextStyle(color: Colors.black87)),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final bool isPassword;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.icon,
    required this.isPassword,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.grey.shade600),
        hintText: hintText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }
}

class CustomCheckbox extends StatelessWidget {
  final bool value;
  final Function(bool) onChanged;
  final String label;

  const CustomCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(
          value: value,
          onChanged: (val) => onChanged(val ?? false),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        Text(label, style: TextStyle(color: Colors.grey.shade700)),
      ],
    );
  }
}

class CustomTextButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;

  const CustomTextButton({
    super.key,
    required this.onPressed,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: Text(label, style: const TextStyle(color: Colors.blue)),
    );
  }
}

class CustomLoginButton extends StatelessWidget {
  final VoidCallback onPressed;

  const CustomLoginButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green.shade700,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Text(
          'LOGIN',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }
}



class CustomFooter extends StatelessWidget {
  const CustomFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Center(
        child: Text(
          'Version 1.0.0',
          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
        ),
      ),
    );
  }
}