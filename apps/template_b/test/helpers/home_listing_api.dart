import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

import 'mocks.dart';

/// Stubs `getRequest<T>` on [api] to return [result] for any arguments.
void stubGet<T extends BaseModel>(
  MockApiHelper api,
  Either<Exception, T> result,
) {
  when(
    () => api.getRequest<T>(
      path: any(named: 'path'),
      create: any(named: 'create'),
      cancelToken: any(named: 'cancelToken'),
      params: any(named: 'params'),
      body: any(named: 'body'),
      headers: any(named: 'headers'),
      onReceiveProgress: any(named: 'onReceiveProgress'),
    ),
  ).thenAnswer((_) async => result);
}

/// Stubs `postRequest<T>` on [api] to return [result] for any arguments.
void stubPost<T extends BaseModel>(
  MockApiHelper api,
  Either<Exception, T> result,
) {
  when(
    () => api.postRequest<T>(
      path: any(named: 'path'),
      create: any(named: 'create'),
      cancelToken: any(named: 'cancelToken'),
      body: any(named: 'body'),
      bodyList: any(named: 'bodyList'),
      headers: any(named: 'headers'),
      onReceiveProgress: any(named: 'onReceiveProgress'),
    ),
  ).thenAnswer((_) async => result);
}

/// Stubs `getRequest<T>` to throw [error].
void stubGetThrows<T extends BaseModel>(MockApiHelper api, Object error) {
  when(
    () => api.getRequest<T>(
      path: any(named: 'path'),
      create: any(named: 'create'),
      cancelToken: any(named: 'cancelToken'),
      params: any(named: 'params'),
      body: any(named: 'body'),
      headers: any(named: 'headers'),
      onReceiveProgress: any(named: 'onReceiveProgress'),
    ),
  ).thenThrow(error);
}

/// Verifies the single `getRequest<T>` call and returns captured (path, params).
({String path, Map<String, dynamic>? params}) captureGet<T extends BaseModel>(
  MockApiHelper api,
) {
  final c = verify(
    () => api.getRequest<T>(
      path: captureAny(named: 'path'),
      create: any(named: 'create'),
      cancelToken: any(named: 'cancelToken'),
      params: captureAny(named: 'params'),
      body: any(named: 'body'),
      headers: any(named: 'headers'),
      onReceiveProgress: any(named: 'onReceiveProgress'),
    ),
  ).captured;
  return (path: c[0] as String, params: c[1] as Map<String, dynamic>?);
}
