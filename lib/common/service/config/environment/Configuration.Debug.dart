import '../../../../utils/data_global.dart';
import '../../../../api/url.dart';

void debugAppSettings() {
  AppDataGlobal.environment = 'DEV';
  mainURL = urlConnectAPI["DEV"]!;
}
