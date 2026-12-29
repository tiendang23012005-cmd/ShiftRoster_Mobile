import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/profile_api.dart';
import '../data/profile_models.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState
    extends State<ChangePasswordScreen> {
  final formKey = GlobalKey<FormState>();

  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  late final ProfileApi api;
  late final AuthProvider auth;

  bool hideCurrentPassword = true;
  bool hideNewPassword = true;
  bool hideConfirmPassword = true;

  bool submitting = false;

  @override
  void initState() {
    super.initState();

    auth = context.read<AuthProvider>();
    api = ProfileApi(auth.client);
  }

  @override
  void dispose() {
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();

    super.dispose();
  }

  bool get validLength {
    return newPasswordController.text.length >= 8;
  }

  bool get differentPassword {
    return newPasswordController.text.isNotEmpty &&
        currentPasswordController.text.isNotEmpty &&
        newPasswordController.text !=
            currentPasswordController.text;
  }

  bool get matchingPassword {
    return confirmPasswordController.text.isNotEmpty &&
        newPasswordController.text ==
            confirmPasswordController.text;
  }

  void showError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFD32F2F),
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> confirmChangePassword() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.lock_reset_rounded,
                color: C.violet,
                size: 32,
              ),

              SizedBox(width: 10),

              Expanded(
                child: Text(
                  'Xác nhận đổi mật khẩu',
                  style: TextStyle(
                    color: C.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn có chắc chắn muốn thay đổi mật khẩu?',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                ),
              ),

              SizedBox(height: 12),

              Text(
                'Sau khi thay đổi thành công, bạn sẽ cần '
                    'đăng nhập lại bằng mật khẩu mới.',
                style: TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Quay lại'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: C.navy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),

                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: C.teal.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 54,
                    color: C.teal,
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Đổi mật khẩu thành công',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: C.navy,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Mật khẩu của bạn đã được cập nhật. '
                      'Vui lòng đăng nhập lại bằng mật khẩu mới.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: C.teal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Đăng nhập lại',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> changePassword() async {
    if (submitting) return;

    FocusScope.of(context).unfocus();

    if (!formKey.currentState!.validate()) {
      return;
    }

    final confirmed = await confirmChangePassword();

    if (!confirmed || !mounted) return;

    setState(() {
      submitting = true;
    });

    try {
      final request = ChangePasswordRequest(
        currentPassword: currentPasswordController.text,
        newPassword: newPasswordController.text,
        confirmPassword: confirmPasswordController.text,
      );

      await api.changePassword(request);

      if (!mounted) {
        await auth.logout();
        return;
      }

      currentPasswordController.clear();
      newPasswordController.clear();
      confirmPasswordController.clear();

      await showSuccessDialog();

      await auth.logout();
    } catch (e) {
      if (!mounted) return;

      showError(ApiClient.message(e));
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            C.navy,
            Color(0xFF33467F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: C.navy.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_reset_rounded,
              color: C.amber,
              size: 44,
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'Bảo mật tài khoản',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Cập nhật mật khẩu để bảo vệ thông tin '
                'cá nhân và tài khoản của bạn.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPasswordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggle,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputAction action = TextInputAction.next,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: C.navy,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),

        const SizedBox(height: 9),

        TextFormField(
          controller: controller,
          enabled: !submitting,
          obscureText: obscureText,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: action,
          keyboardType: TextInputType.visiblePassword,
          onChanged: (_) {
            setState(() {});
          },
          onFieldSubmitted: (_) {
            if (action == TextInputAction.done) {
              changePassword();
            }
          },
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 14,
            ),

            prefixIcon: Icon(
              icon,
              color: C.violet,
              size: 22,
            ),

            suffixIcon: IconButton(
              tooltip: obscureText
                  ? 'Hiện mật khẩu'
                  : 'Ẩn mật khẩu',
              onPressed: submitting ? null : onToggle,
              icon: Icon(
                obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: Colors.blueGrey,
                size: 21,
              ),
            ),

            filled: true,
            fillColor: C.bg,

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFFE6EAF2),
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: C.violet,
                width: 1.5,
              ),
            ),

            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Colors.redAccent,
              ),
            ),

            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Colors.redAccent,
                width: 1.5,
              ),
            ),

            errorMaxLines: 2,
          ),

          validator: validator,
        ),
      ],
    );
  }

  Widget buildPasswordForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE6EAF2),
        ),
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.password_rounded,
                  color: C.violet,
                  size: 24,
                ),

                SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'Thông tin mật khẩu',
                    style: TextStyle(
                      color: C.navy,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            const Divider(
              height: 1,
              color: Color(0xFFEDF0F6),
            ),

            const SizedBox(height: 20),

            buildPasswordField(
              label: 'Mật khẩu hiện tại',
              hint: 'Nhập mật khẩu hiện tại',
              controller: currentPasswordController,
              obscureText: hideCurrentPassword,
              icon: Icons.lock_outline_rounded,
              onToggle: () {
                setState(() {
                  hideCurrentPassword = !hideCurrentPassword;
                });
              },
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập mật khẩu hiện tại.';
                }

                return null;
              },
            ),

            const SizedBox(height: 20),

            buildPasswordField(
              label: 'Mật khẩu mới',
              hint: 'Nhập mật khẩu mới',
              controller: newPasswordController,
              obscureText: hideNewPassword,
              icon: Icons.lock_reset_rounded,
              onToggle: () {
                setState(() {
                  hideNewPassword = !hideNewPassword;
                });
              },
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập mật khẩu mới.';
                }

                if (value.length < 8) {
                  return 'Mật khẩu phải có ít nhất 8 ký tự.';
                }

                if (value == currentPasswordController.text) {
                  return 'Mật khẩu mới phải khác mật khẩu hiện tại.';
                }

                return null;
              },
            ),

            const SizedBox(height: 20),

            buildPasswordField(
              label: 'Xác nhận mật khẩu mới',
              hint: 'Nhập lại mật khẩu mới',
              controller: confirmPasswordController,
              obscureText: hideConfirmPassword,
              icon: Icons.verified_user_outlined,
              action: TextInputAction.done,
              onToggle: () {
                setState(() {
                  hideConfirmPassword = !hideConfirmPassword;
                });
              },
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng xác nhận mật khẩu mới.';
                }

                if (value != newPasswordController.text) {
                  return 'Mật khẩu xác nhận không khớp.';
                }

                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildRequirement({
    required String text,
    required bool valid,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            valid
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: valid ? C.teal : Colors.blueGrey,
            size: 20,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: valid ? C.teal : Colors.blueGrey,
                fontWeight: valid
                    ? FontWeight.w600
                    : FontWeight.w400,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildRequirementsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE6EAF2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                color: C.teal,
                size: 23,
              ),

              SizedBox(width: 10),

              Expanded(
                child: Text(
                  'Yêu cầu mật khẩu',
                  style: TextStyle(
                    color: C.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          buildRequirement(
            text: 'Mật khẩu có ít nhất 8 ký tự.',
            valid: validLength,
          ),

          buildRequirement(
            text: 'Khác với mật khẩu hiện tại.',
            valid: differentPassword,
          ),

          buildRequirement(
            text: 'Mật khẩu xác nhận trùng khớp.',
            valid: matchingPassword,
          ),
        ],
      ),
    );
  }

  Widget buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: C.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFFB76E00),
            size: 23,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Không chia sẻ mật khẩu với người khác. '
                  'Sau khi đổi mật khẩu thành công, bạn sẽ '
                  'cần đăng nhập lại.',
              style: TextStyle(
                color: Color(0xFF8C600C),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSubmitButton() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Color(0xFFE6EAF2),
            ),
          ),
        ),
        child: FilledButton.icon(
          onPressed: submitting ? null : changePassword,
          style: FilledButton.styleFrom(
            backgroundColor: C.navy,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: submitting
              ? const SizedBox(
            width: 21,
            height: 21,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
            ),
          )
              : const Icon(
            Icons.lock_reset_rounded,
            size: 23,
          ),
          label: Text(
            submitting
                ? 'Đang cập nhật...'
                : 'Đổi mật khẩu',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !submitting,
      child: Scaffold(
        backgroundColor: C.bg,

        appBar: AppBar(
          backgroundColor: C.navy,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'Đổi mật khẩu',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        body: ListView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            16,
            18,
            16,
            30,
          ),
          children: [
            buildHeader(),

            const SizedBox(height: 18),

            buildPasswordForm(),

            const SizedBox(height: 18),

            buildRequirementsCard(),

            const SizedBox(height: 18),

            buildNotice(),
          ],
        ),

        bottomNavigationBar: buildSubmitButton(),
      ),
    );
  }
}
