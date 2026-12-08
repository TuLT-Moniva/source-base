import '../../../../api/url.dart';
import '../../../../utils/data_global.dart';

void uatAppSettings() {
  AppDataGlobal.environment = 'UAT';
  mainURL = urlConnectAPI["UAT"]!;
}
