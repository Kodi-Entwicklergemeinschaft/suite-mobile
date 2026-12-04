import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/bottom_navigation/data/repo_impl/bottom_navigation_repo_impl.dart';
import 'package:template_b/feat/bottom_navigation/data/service/bottom_navigation_service.dart';
import 'package:template_b/feat/bottom_navigation/domain/repository/bottom_navigation_repo.dart';
import 'package:template_b/feat/bottom_navigation/domain/usecase/bottom_navigation_usecase.dart';
import 'package:template_b/feat/bottom_navigation/model/request_model/bottom_navigation_config_request_model.dart';
import 'package:template_b/feat/bottom_navigation/model/response_model/bottom_navigation_config_response_model.dart';

import '../../../helpers/mocks.dart';

class _MockService extends Mock implements BottomNavigationService {}

class _MockRepo extends Mock implements BottomNavigationRepo {}

void main() {
  // This build reads this config from the bundled assets/config JSON
  // (also in live mode); covered in test/offline/offline_mode_test.dart.

  final req = BottomNavigationConfigRequestModel();
  final resp = BottomNavigationConfigResponseModel(message: 'ok');
  final err = Exception('boom');

  setUpAll(() => registerFallbackValue(req));

  group('BottomNavigationService', () {});

  group('Repo + usecase', () {
    test('repo delegates to service', () async {
      final s = _MockService();
      when(
        () => s.getBottomNavigationConfig(any()),
      ).thenAnswer((_) async => Right(resp));
      expect(
        (await BottomNavigationRepoImpl(
          bottomNavigationService: s,
        ).getBottomNavigationConfig(req)).isRight(),
        true,
      );
      when(
        () => s.getBottomNavigationConfig(any()),
      ).thenAnswer((_) async => Left(err));
      expect(
        (await BottomNavigationRepoImpl(
          bottomNavigationService: s,
        ).getBottomNavigationConfig(req)).isLeft(),
        true,
      );
    });

    test('usecase delegates to repo', () async {
      final r = _MockRepo();
      when(
        () => r.getBottomNavigationConfig(any()),
      ).thenAnswer((_) async => Right(resp));
      final out = await BottomNavigationUsecase(
        bottomNavigationRepo: r,
      ).call(req);
      expect(out.toOption().toNullable(), resp);
      when(
        () => r.getBottomNavigationConfig(any()),
      ).thenAnswer((_) async => Left(err));
      final l = await BottomNavigationUsecase(
        bottomNavigationRepo: r,
      ).call(req);
      expect(l.swap().toOption().toNullable(), err);
    });
  });
}
