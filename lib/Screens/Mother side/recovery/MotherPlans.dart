import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'CustomRecoveryPlan.dart';
import 'PurchasedPlan.dart';

class MotherPlansTabScreen extends StatelessWidget {
  const MotherPlansTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: PBMCTheme.cardColor,
          iconTheme: const IconThemeData(color: Colors.white),
          bottom: TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,

            tabs: const [
              Tab(text: 'Purchased'),
              Tab(text: 'Custom'),
            ],
          ),
          title: Text(
            'My Plans',
            style: TextStyle(color: Colors.white),
          ),
        ),
        body: PBMCTheme.buildBackground(
        child:const TabBarView(
          children: [
            PurchasedPlansScreen(),
            CustomRecoveryPlansScreen(),
          ],
        ),
      ),
    )
    );
  }
}