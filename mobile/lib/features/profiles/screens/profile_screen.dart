import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/profile_api.dart';
import '../data/profile_models.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.changePasswordPage,
  });

  final WidgetBuilder changePasswordPage;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileApi api;

  final formKey = GlobalKey<FormState>();

  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  ProfileModel? profile;

  bool loading = true;
  bool saving = false;
  bool editing = false;
  bool refreshing = false;

  String? errorMessage;

  @override
  void initState() {
    super.initState();

    api = ProfileApi(
      context.read<AuthProvider>().client,
    );

    loadProfile();
  }

  @override
  void dispose() {
    phoneController.dispose();
    addressController.dispose();

    super.dispose();
  }

  Future<void> loadProfile() async {
    if (refreshing || saving || editing) return;

    setState(() {
      refreshing = true;
      errorMessage = null;
    });

    try {
      final result = await api.getMyProfile();

      if (!mounted) return;

      phoneController.text = result.phone ?? '';
      addressController.text = result.address ?? '';

      setState(() {
        profile = result;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = ApiClient.message(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          refreshing = false;
        });
      }
    }
  }

  void startEditing() {
    if (profile == null || saving || refreshing) return;

    phoneController.text = profile!.phone ?? '';
    addressController.text = profile!.address ?? '';

    setState(() {
      editing = true;
    });
  }

  void cancelEditing() {
    if (saving) return;

    FocusScope.of(context).unfocus();

    phoneController.text = profile?.phone ?? '';
    addressController.text = profile?.address ?? '';

    setState(() {
      editing = false;
    });
  }

  void showMessage(
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? const Color(0xFFD32F2F)
            : C.teal,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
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

  Future<bool> confirmUpdate() async {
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
                Icons.edit_note_rounded,
                color: C.teal,
                size: 30,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Xác nhận cập nhật',
                  style: TextStyle(
                    color: C.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bạn có muốn lưu những thay đổi trong hồ sơ?',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 16),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Số điện thoại',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        profileDisplayValue(
                          phoneController.text.trim(),
                        ),
                        style: const TextStyle(
                          color: C.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const Divider(height: 24),

                      const Text(
                        'Địa chỉ',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        profileDisplayValue(
                          addressController.text.trim(),
                        ),
                        style: const TextStyle(
                          color: C.navy,
                          fontWeight: FontWeight.w600,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
                backgroundColor: C.teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Lưu thay đổi'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> saveProfile() async {
    if (saving || profile == null) return;

    FocusScope.of(context).unfocus();

    if (!formKey.currentState!.validate()) {
      return;
    }

    final phone = phoneController.text.trim();
    final address = addressController.text.trim();

    if (phone == (profile!.phone ?? '') &&
        address == (profile!.address ?? '')) {
      showMessage('Bạn chưa thay đổi thông tin.');

      return;
    }

    final confirmed = await confirmUpdate();

    if (!confirmed || !mounted) return;

    setState(() {
      saving = true;
    });

    try {
      final request = UpdateProfileRequest(
        phone: phone,
        address: address,
      );

      final result = await api.updateMyProfile(request);

      if (!mounted) return;

      phoneController.text = result.phone ?? '';
      addressController.text = result.address ?? '';

      setState(() {
        profile = result;
        editing = false;
      });

      showMessage('Cập nhật hồ sơ thành công.');
    } catch (e) {
      if (!mounted) return;

      showMessage(
        ApiClient.message(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  Future<void> openChangePassword() async {
    if (editing || saving) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: widget.changePasswordPage,
      ),
    );
  }

  Color getStatusColor(ProfileModel data) {
    if (data.isActive) {
      return C.teal;
    }

    if (data.isPending) {
      return const Color(0xFFB76E00);
    }

    return const Color(0xFFD32F2F);
  }

  IconData getRoleIcon(ProfileModel data) {
    if (data.isAdmin) {
      return Icons.admin_panel_settings_rounded;
    }

    if (data.isHR) {
      return Icons.groups_rounded;
    }

    return Icons.person_rounded;
  }

  Widget buildProfileHeader(ProfileModel data) {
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
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: C.navy.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white54,
                width: 2,
              ),
            ),
            child: CircleAvatar(
              radius: 43,
              backgroundColor: Colors.white,
              child: Text(
                data.initials,
                style: const TextStyle(
                  color: C.navy,
                  fontSize: 31,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            data.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            data.employeeCode,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.15,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      getRoleIcon(data),
                      color: C.amber,
                      size: 18,
                    ),

                    const SizedBox(width: 7),

                    Text(
                      data.roleLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: getStatusColor(data),
                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(width: 7),

                    Text(
                      data.statusLabel,
                      style: TextStyle(
                        color: getStatusColor(data),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? action,
  }) {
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: C.violet.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: C.violet,
                  size: 22,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: C.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              if (action != null) action,
            ],
          ),

          const SizedBox(height: 16),

          const Divider(
            height: 1,
            color: Color(0xFFEDF0F6),
          ),

          const SizedBox(height: 16),

          ...children,
        ],
      ),
    );
  }

  Widget buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 21,
            color: Colors.blueGrey,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  value,
                  style: TextStyle(
                    color: valueColor ?? C.navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPersonalInformation(ProfileModel data) {
    return buildSection(
      title: 'Thông tin cá nhân',
      icon: Icons.person_outline_rounded,
      children: [
        buildInfoRow(
          icon: Icons.badge_outlined,
          label: 'Mã nhân viên',
          value: data.employeeCode,
        ),

        buildInfoRow(
          icon: Icons.person_outline,
          label: 'Họ và tên',
          value: data.fullName,
        ),

        buildInfoRow(
          icon: Icons.email_outlined,
          label: 'Email',
          value: data.email,
        ),

        buildInfoRow(
          icon: Icons.calendar_today_outlined,
          label: 'Ngày tạo tài khoản',
          value: data.formattedCreatedAt,
        ),
      ],
    );
  }

  Widget buildWorkInformation(ProfileModel data) {
    return buildSection(
      title: 'Thông tin công việc',
      icon: Icons.work_outline_rounded,
      children: [
        buildInfoRow(
          icon: Icons.business_outlined,
          label: 'Phòng ban',
          value: data.departmentText,
        ),

        buildInfoRow(
          icon: Icons.work_outline,
          label: 'Chức vụ',
          value: data.positionText,
        ),

        buildInfoRow(
          icon: Icons.manage_accounts_outlined,
          label: 'Vai trò',
          value: data.roleLabel,
          valueColor: C.violet,
        ),

        buildInfoRow(
          icon: Icons.verified_user_outlined,
          label: 'Trạng thái tài khoản',
          value: data.statusLabel,
          valueColor: getStatusColor(data),
        ),
      ],
    );
  }

  Widget buildPhoneField() {
    return TextFormField(
      controller: phoneController,
      enabled: !saving,
      keyboardType: TextInputType.phone,
      maxLength: 16,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'Số điện thoại',
        hintText: 'Nhập số điện thoại',
        prefixIcon: const Icon(
          Icons.phone_outlined,
          color: C.violet,
        ),
        filled: true,
        fillColor: C.bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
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
      ),
      validator: (value) {
        final phone = value?.trim() ?? '';

        if (phone.isEmpty) {
          return null;
        }

        final phonePattern = RegExp(r'^\+?[0-9]{9,15}$');

        if (!phonePattern.hasMatch(phone)) {
          return 'Số điện thoại không hợp lệ.';
        }

        return null;
      },
    );
  }

  Widget buildAddressField() {
    return TextFormField(
      controller: addressController,
      enabled: !saving,
      maxLength: 250,
      minLines: 3,
      maxLines: 4,
      keyboardType: TextInputType.streetAddress,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: 'Địa chỉ',
        hintText: 'Nhập địa chỉ hiện tại',
        alignLabelWithHint: true,
        prefixIcon: const Icon(
          Icons.location_on_outlined,
          color: C.violet,
        ),
        filled: true,
        fillColor: C.bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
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
      ),
      validator: (value) {
        if (value != null && value.trim().length > 250) {
          return 'Địa chỉ không được vượt quá 250 ký tự.';
        }

        return null;
      },
    );
  }

  Widget buildEditButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: saving ? null : cancelEditing,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: Colors.blueGrey,
              side: const BorderSide(
                color: Color(0xFFD8DDE8),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            child: const Text(
              'Hủy',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: saving ? null : saveProfile,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 48),
              backgroundColor: C.teal,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            icon: saving
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : const Icon(
              Icons.save_outlined,
              size: 20,
            ),
            label: Text(
              saving ? 'Đang lưu...' : 'Lưu thay đổi',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildContactInformation(ProfileModel data) {
    return buildSection(
      title: 'Thông tin liên hệ',
      icon: Icons.contact_phone_outlined,
      action: editing
          ? null
          : IconButton(
        tooltip: 'Chỉnh sửa thông tin',
        onPressed: refreshing ? null : startEditing,
        icon: const Icon(
          Icons.edit_outlined,
          color: C.violet,
        ),
      ),
      children: [
        if (!editing) ...[
          buildInfoRow(
            icon: Icons.phone_outlined,
            label: 'Số điện thoại',
            value: data.phoneText,
          ),

          buildInfoRow(
            icon: Icons.location_on_outlined,
            label: 'Địa chỉ',
            value: data.addressText,
          ),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: refreshing ? null : startEditing,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                foregroundColor: C.violet,
                side: const BorderSide(
                  color: C.violet,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              icon: const Icon(
                Icons.edit_outlined,
                size: 19,
              ),
              label: const Text(
                'Chỉnh sửa thông tin',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ] else ...[
          Form(
            key: formKey,
            child: Column(
              children: [
                buildPhoneField(),

                const SizedBox(height: 12),

                buildAddressField(),

                const SizedBox(height: 16),

                buildEditButtons(),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget buildSecurityCard() {
    return buildSection(
      title: 'Bảo mật tài khoản',
      icon: Icons.security_rounded,
      children: [
        Material(
          color: C.bg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: editing || saving
                ? null
                : openChangePassword,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: C.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      color: Color(0xFFB76E00),
                      size: 24,
                    ),
                  ),

                  const SizedBox(width: 12),

                  const Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đổi mật khẩu',
                          style: TextStyle(
                            color: C.navy,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        SizedBox(height: 5),

                        Text(
                          'Cập nhật mật khẩu đăng nhập',
                          style: TextStyle(
                            color: Colors.blueGrey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 17,
                    color: C.violet,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: C.violet.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: C.violet,
            size: 23,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Bạn chỉ có thể cập nhật số điện thoại và địa chỉ. '
                  'Vui lòng liên hệ bộ phận nhân sự nếu cần thay đổi '
                  'các thông tin khác.',
              style: TextStyle(
                color: C.violet,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 58,
              color: Colors.redAccent,
            ),

            const SizedBox(height: 16),

            const Text(
              'Không thể tải hồ sơ',
              style: TextStyle(
                color: C.navy,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              errorMessage ?? 'Đã xảy ra lỗi.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.blueGrey,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 18),

            OutlinedButton.icon(
              onPressed: refreshing ? null : loadProfile,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = profile;

    return Scaffold(
      backgroundColor: C.bg,

      appBar: AppBar(
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Hồ sơ cá nhân',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: refreshing || saving || editing
                ? null
                : loadProfile,
            icon: const Icon(
              Icons.refresh_rounded,
              color: Colors.white,
            ),
          ),
        ],
      ),

      body: loading
          ? const Center(
        child: CircularProgressIndicator(
          color: C.navy,
        ),
      )
          : errorMessage != null || data == null
          ? buildErrorState()
          : RefreshIndicator(
        onRefresh: loadProfile,
        color: C.navy,
        child: ListView(
          physics:
          const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            16,
            18,
            16,
            30,
          ),
          children: [
            buildProfileHeader(data),

            const SizedBox(height: 18),

            buildPersonalInformation(data),

            const SizedBox(height: 18),

            buildContactInformation(data),

            const SizedBox(height: 18),

            buildWorkInformation(data),

            const SizedBox(height: 18),

            buildSecurityCard(),

            const SizedBox(height: 18),

            buildNotice(),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
