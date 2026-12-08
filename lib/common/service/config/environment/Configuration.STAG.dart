import '../../../../api/url.dart';
import '../../../../utils/data_global.dart';

void stagAppSettings() {
  AppDataGlobal.environment = 'STAG';
  mainURL = urlConnectAPI["STAG"]!;
}
