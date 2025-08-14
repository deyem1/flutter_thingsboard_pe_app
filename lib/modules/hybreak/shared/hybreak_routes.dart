import 'package:fluro/fluro.dart';
import 'package:thingsboard_app/config/routes/router.dart';
import 'package:thingsboard_app/core/context/tb_context.dart';
import 'package:thingsboard_app/modules/hybreak/home/hybreak_home_page.dart';
import 'package:thingsboard_app/modules/nfc/hybreak_nfc_page.dart';

class HybreakRoutes extends TbRoutes {
  HybreakRoutes(TbContext tbContext) : super(tbContext);

  @override
  void doRegisterRoutes(router) {
    router.define('/hybreak', handler: Handler(handlerFunc: (context, __) => HybreakHomePage(tbContext)));
    router.define('/hybreak/nfc', handler: Handler(handlerFunc: (context, __) => const HybreakNfcPage()));
  }
}


