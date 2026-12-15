import 'package:flutter/widgets.dart';

import '../../app/localization/app_localizations.dart';
import '../network/api_exception.dart';

/// Localized, user-friendly text for a failed request (based on the DioException type).
String apiErrorText(BuildContext context, ApiException e) {
  switch (e.kind) {
    case ApiErrorKind.noConnection:
      return context.t('err_no_connection');
    case ApiErrorKind.timeout:
      return context.t('err_timeout');
    case ApiErrorKind.server:
      return context.t('err_server', [e.statusCode ?? '?']);
    case ApiErrorKind.badResponse:
      return context.t('err_bad_response');
    case ApiErrorKind.cancelled:
    case ApiErrorKind.unknown:
      return context.t('err_unknown');
  }
}
