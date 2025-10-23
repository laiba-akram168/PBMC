import 'package:get/get.dart';

class NavController extends GetxController {
  final currentIndex = 0.obs;
  void changeTab(int i) => currentIndex.value = i;
}
