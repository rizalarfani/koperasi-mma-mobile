import 'package:get/get.dart';

import '../modules/onboarding/views/onboarding_view.dart';
import '../modules/onboarding/bindings/onboarding_binding.dart';
import '../modules/login/views/login_view.dart';
import '../modules/login/bindings/login_binding.dart';
import '../modules/register/views/register_view.dart';
import '../modules/register/bindings/register_binding.dart';
import '../modules/register/views/otp_view.dart';
import '../modules/register/bindings/otp_binding.dart';
import '../modules/register/views/create_password_view.dart';
import '../modules/register/bindings/create_password_binding.dart';
import '../modules/register/views/complete_profile_view.dart';
import '../modules/register/bindings/complete_profile_binding.dart';
import '../modules/register/views/bank_account_view.dart';
import '../modules/register/bindings/bank_account_binding.dart';
import '../modules/register/views/terms_agreement_view.dart';
import '../modules/register/bindings/terms_agreement_binding.dart';
import '../modules/forgot_password/views/forgot_password_view.dart';
import '../modules/forgot_password/bindings/forgot_password_binding.dart';
import '../modules/forgot_password/views/reset_otp_view.dart';
import '../modules/forgot_password/bindings/reset_otp_binding.dart';
import '../modules/forgot_password/views/new_password_view.dart';
import '../modules/forgot_password/bindings/new_password_binding.dart';
import '../modules/register/views/password_success_view.dart';
import '../modules/register/bindings/password_success_binding.dart';

import '../modules/home/views/home_view.dart';
import '../modules/home/bindings/home_binding.dart';

import '../modules/profile/views/profile_view.dart';
import '../modules/profile/bindings/profile_binding.dart';
import '../modules/profile/views/security_view.dart';
import '../modules/profile/bindings/security_binding.dart';
import '../modules/profile/views/transaction_pin_view.dart';
import '../modules/profile/bindings/transaction_pin_binding.dart';

import '../modules/personal_detail/views/personal_detail_view.dart';
import '../modules/personal_detail/bindings/personal_detail_binding.dart';
import '../modules/edit_personal/views/edit_personal_view.dart';
import '../modules/edit_personal/bindings/edit_personal_binding.dart';
import '../modules/member_card/views/member_card_view.dart';
import '../modules/member_card/bindings/member_card_binding.dart';

import '../modules/notification/views/notification_view.dart';
import '../modules/notification/bindings/notification_binding.dart';

import '../modules/notification/views/notification_detail_view.dart';

import '../modules/loan/views/loan_simulation_view.dart';
import '../modules/loan/bindings/loan_simulation_binding.dart';

import '../modules/loan/views/loan_result_view.dart';
import '../modules/loan/bindings/loan_result_binding.dart';

import '../modules/loan/views/loan_list_view.dart';
import '../modules/loan/bindings/loan_list_binding.dart';
import '../modules/loan/views/loan_detail_view.dart';
import '../modules/loan/bindings/loan_detail_binding.dart';
import '../modules/loan/views/pembiayaan_simulasi_view.dart';
import '../modules/loan/bindings/pembiayaan_simulasi_binding.dart';
import '../modules/loan/views/pengajuan_pembiayaan_view.dart';
import '../modules/loan/bindings/pengajuan_pembiayaan_binding.dart';
import '../modules/loan/views/pembiayaan_detail_view.dart';
import '../modules/loan/bindings/pembiayaan_detail_binding.dart';

import '../modules/pin_entry/bindings/pin_entry_binding.dart';
import '../modules/pin_entry/views/pin_entry_view.dart';
import '../modules/simpanan/views/simpanan_view.dart';
import '../modules/simpanan/bindings/simpanan_binding.dart';
import '../modules/simpanan/views/simpanan_detail_view.dart';
import '../modules/simpanan/bindings/simpanan_detail_binding.dart';
import '../modules/simpanan/views/tarik_dana_view.dart';
import '../modules/simpanan/bindings/tarik_dana_binding.dart';
import '../modules/simpanan/views/setoran_rutin_view.dart';
import '../modules/simpanan/bindings/setoran_rutin_binding.dart';
import '../modules/simpanan/views/pengajuan_saya_view.dart';
import '../modules/simpanan/bindings/pengajuan_saya_binding.dart';
import '../modules/simpanan/views/pengajuan_detail_view.dart';
import '../modules/simpanan/bindings/pengajuan_detail_binding.dart';

import '../modules/transaksi/views/transaksi_view.dart';
import '../modules/transaksi/bindings/transaksi_binding.dart';
import '../modules/transaksi/views/transaksi_detail_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static final pages = <GetPage>[
    GetPage(
      name: AppRoutes.loanList,
      page: () => const LoanListView(),
      transition: Transition.noTransition,
      binding: LoanListBinding(),
    ),
    GetPage(
      name: AppRoutes.loanDetail,
      page: () => const LoanDetailView(),
      binding: LoanDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.pembiayaanSimulasi,
      page: () => const PembiayaanSimulasiView(),
      binding: PembiayaanSimulasiBinding(),
    ),
    GetPage(
      name: AppRoutes.pembiayaanAjukan,
      page: () => const PengajuanPembiayaanView(),
      binding: PengajuanPembiayaanBinding(),
    ),
    GetPage(
      name: AppRoutes.pembiayaanDetail,
      page: () => const PembiayaanDetailView(),
      binding: PembiayaanDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.simpanan,
      page: () => const SimpananView(),
      transition: Transition.noTransition,
      binding: SimpananBinding(),
    ),
    GetPage(
      name: AppRoutes.simpananDetail,
      page: () => const SimpananDetailView(),
      binding: SimpananDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.tarikDana,
      page: () => const TarikDanaView(),
      binding: TarikDanaBinding(),
    ),
    GetPage(
      name: AppRoutes.setoranRutin,
      page: () => const SetoranRutinView(),
      binding: SetoranRutinBinding(),
    ),
    GetPage(
      name: AppRoutes.pengajuanSaya,
      page: () => const PengajuanSayaView(),
      binding: PengajuanSayaBinding(),
    ),
    GetPage(
      name: AppRoutes.pengajuanDetail,
      page: () => const PengajuanDetailView(),
      binding: PengajuanDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.transaksi,
      page: () => const TransaksiView(),
      transition: Transition.noTransition,
      binding: TransaksiBinding(),
    ),
    GetPage(
      name: AppRoutes.transaksiDetail,
      page: () => const TransaksiDetailView(),
    ),
    GetPage(
      name: AppRoutes.loanResult,
      page: () => const LoanResultView(),
      binding: LoanResultBinding(),
    ),
    GetPage(
      name: AppRoutes.loanSimulation,
      page: () => const LoanSimulationView(),
      binding: LoanSimulationBinding(),
    ),
    GetPage(
      name: AppRoutes.notificationDetail,
      page: () => const NotificationDetailView(),
    ),
    GetPage(
      name: AppRoutes.notification,
      page: () => const NotificationView(),
      binding: NotificationBinding(),
    ),
    GetPage(
      name: AppRoutes.personalDetail,
      page: () => const PersonalDetailView(),
      binding: PersonalDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.editPersonal,
      page: () => const EditPersonalView(),
      binding: EditPersonalBinding(),
    ),
    GetPage(
      name: AppRoutes.memberCard,
      page: () => const MemberCardView(),
      binding: MemberCardBinding(),
    ),
    GetPage(
      name: AppRoutes.security,
      page: () => const SecurityView(),
      binding: SecurityBinding(),
    ),
    GetPage(
      name: AppRoutes.transactionPin,
      page: () => const TransactionPinView(),
      binding: TransactionPinBinding(),
    ),
    GetPage(
      name: AppRoutes.pinEntry,
      page: () => const PinEntryView(),
      binding: PinEntryBinding(),
      fullscreenDialog: true,
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileView(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterView(),
      binding: RegisterBinding(),
    ),
    GetPage(
      name: AppRoutes.otp,
      page: () => const OtpView(),
      binding: OtpBinding(),
    ),
    GetPage(
      name: AppRoutes.createPassword,
      page: () => const CreatePasswordView(),
      binding: CreatePasswordBinding(),
    ),
    GetPage(
      name: AppRoutes.completeProfile,
      page: () => const CompleteProfileView(),
      binding: CompleteProfileBinding(),
    ),
    GetPage(
      name: AppRoutes.bankAccount,
      page: () => const BankAccountView(),
      binding: BankAccountBinding(),
    ),
    GetPage(
      name: AppRoutes.termsAgreement,
      page: () => const TermsAgreementView(),
      binding: TermsAgreementBinding(),
    ),
    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordView(),
      binding: ForgotPasswordBinding(),
    ),
    GetPage(
      name: AppRoutes.resetOtp,
      page: () => const ResetOtpView(),
      binding: ResetOtpBinding(),
    ),
    GetPage(
      name: AppRoutes.newPassword,
      page: () => const NewPasswordView(),
      binding: NewPasswordBinding(),
    ),
    GetPage(
      name: AppRoutes.passwordSuccess,
      page: () => const PasswordSuccessView(),
      binding: PasswordSuccessBinding(),
    ),
  ];
}
