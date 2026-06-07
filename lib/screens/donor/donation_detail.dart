import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../models/donation_model.dart';
import '../receiver/donation_detail_screen.dart';

// Alias — Donor melihat detail donasi miliknya sendiri
class DonationDetailScreenDonor extends StatelessWidget {
  final DonationModel donation;
  final UserModel user;
  const DonationDetailScreenDonor(
      {super.key, required this.donation, required this.user});

  @override
  Widget build(BuildContext context) {
    return DonationDetailScreen(donation: donation, user: user);
  }
}
