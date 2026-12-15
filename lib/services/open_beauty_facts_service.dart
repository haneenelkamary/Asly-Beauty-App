import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/api_product.dart';

/// All HTTP calls to Open Beauty Facts live here (never inside widgets). Read-only GET requests.
///
/// Endpoints (see the Open Food Facts API documentation, the same server software powers Open Beauty Facts):
///  - `GET /api/v2/search`      structured search, pagination with `page` / `page_size`. It has NO full-text search.
///  - `GET /cgi/search.pl`      the older search that supports `search_terms` (used when the user types a query).
///  - `GET /api/v2/product/{barcode}.json`  one product by barcode.
///
/// No custom headers are sent: that keeps the browser request "simple" so no CORS pre-flight is needed.
class OpenBeautyFactsService {
  static const baseUrl = 'https://world.openbeautyfacts.org';
  static const pageSize = 24;
  static const _fields =
      'code,product_name,brands,categories,categories_tags,ingredients_text,'
      'image_front_url,image_front_small_url,image_url,quantity,generic_name';

  final Dio _dio;

  OpenBeautyFactsService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 25),
            ),
          );

  /// One page of products. An empty [query] browses the whole catalogue (v2), otherwise it is a keyword search.
  Future<ApiPage> searchProducts({String query = '', int page = 1, CancelToken? cancelToken}) async {
    final text = query.trim();
    try {
      final response = text.isEmpty
          ? await _dio.get<Object?>(
              '/api/v2/search',
              queryParameters: {'fields': _fields, 'page': page, 'page_size': pageSize},
              cancelToken: cancelToken,
            )
          : await _dio.get<Object?>(
              '/cgi/search.pl',
              queryParameters: {
                'search_terms': text,
                'search_simple': 1,
                'action': 'process',
                'json': 1,
                'fields': _fields,
                'page': page,
                'page_size': pageSize,
              },
              cancelToken: cancelToken,
            );
      return ApiPage.fromJson(_toMap(response.data), page: page, pageSize: pageSize);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// One product by barcode, or null when Open Beauty Facts does not know the barcode.
  Future<ApiProduct?> getProduct(String barcode) async {
    try {
      final response = await _dio.get<Object?>('/api/v2/product/$barcode.json', queryParameters: {'fields': _fields});
      final body = _toMap(response.data);
      final product = body['product'];
      if (product is! Map) return null;
      final parsed = ApiProduct.fromJson({...asMap(product), 'code': asString(product['code']) ?? barcode});
      return parsed.isUsable ? parsed : null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDio(e);
    }
  }

  /// The server normally returns JSON, but a proxy or error page may return text: never trust the type.
  Map<String, dynamic> _toMap(Object? data) {
    if (data is Map) return asMap(data);
    if (data is String) {
      try {
        return asMap(jsonDecode(data));
      } on FormatException {
        throw const ApiException(ApiErrorKind.badResponse);
      }
    }
    throw const ApiException(ApiErrorKind.badResponse);
  }
}
