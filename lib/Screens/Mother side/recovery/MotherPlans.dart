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
        backgroundColor: PBMCTheme.scaffoldBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: PBMCTheme.primaryGradient,
            ),
          ),
          title: const Text(
            'My Recovery Plans',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(50),
            child: Container(
              decoration: BoxDecoration(
                color: PBMCTheme.cardColor.withOpacity(0.3),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
              ),
              child: TabBar(
                indicatorColor: Colors.white,
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white.withOpacity(0.6),
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.normal,
                  fontSize: 15,
                ),
                tabs: const [
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_bag, size: 18),
                        SizedBox(width: 8),
                        Text('Purchased'),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.edit_note, size: 18),
                        SizedBox(width: 8),
                        Text('Custom'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: PBMCTheme.buildBackground(
          child: const TabBarView(
            children: [
              PurchasedPlansScreen(),
              CustomRecoveryPlansScreen(),
            ],
          ),
        ),
      ),
    );
  }
}