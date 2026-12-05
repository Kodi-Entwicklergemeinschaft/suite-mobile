import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/upload_ad/controller/upload_ad_controller.dart';
import 'package:template_b/feat/upload_ad/data/repo_impl/upload_ad_repo_impl.dart';
import 'package:template_b/feat/upload_ad/data/service/upload_ad_service.dart';
import 'package:template_b/feat/upload_ad/domain/repo/upload_ad_repo.dart';
import 'package:template_b/feat/upload_ad/domain/usecase/upload_ad_usecase.dart';
import 'package:template_b/feat/upload_ad/model/request_model/upload_ad_request_model.dart';
import 'package:template_b/feat/upload_ad/model/response_model/upload_ad_response_model.dart';
import 'package:template_b/feat/upload_ad/state/upload_ad_state.dart';

import '../../helpers/mocks.dart';
import '../../helpers/provider_container.dart';

class MockUploadAdService extends Mock implements UploadAdService {}

class MockUploadAdRepo extends Mock implements UploadAdRepo {}

void main() {
  setUpAll(() {
    registerFallbackValue(UploadAdRequestModel());
  });

  group('models (unimplemented stubs)', () {
    test('request model fromJson/toJson throw UnimplementedError', () {
      expect(
        () => UploadAdRequestModel().toJson(),
        throwsA(isA<UnimplementedError>()),
      );
      expect(
        () => UploadAdRequestModel().fromJson({}),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('response model fromJson/toJson throw UnimplementedError', () {
      expect(
        () => UploadAdResponseModel().toJson(),
        throwsA(isA<UnimplementedError>()),
      );
      expect(
        () => UploadAdResponseModel().fromJson({}),
        throwsA(isA<UnimplementedError>()),
      );
    });
  });

  group('UploadAddState', () {
    test('copyWith replaces and preserves', () {
      final file = File('a.png');
      final s = UploadAddState(null, null);
      final a = s.copyWith(packageName: 'gold');
      expect(a.packageName, 'gold');
      expect(a.imageFile, isNull);
      final b = a.copyWith(imageFile: file);
      expect(b.packageName, 'gold');
      expect(b.imageFile, same(file));
    });

    test('copyWith cannot clear a value (null keeps previous)', () {
      final s = UploadAddState('p', File('a.png'));
      final c = s.copyWith(packageName: null, imageFile: null);
      expect(c.packageName, 'p');
      expect(c.imageFile, isNotNull);
    });
  });

  group('UploadAdService (not implemented yet)', () {
    test('both calls return Left', () async {
      final service = UploadAdService(apiHelper: MockApiHelper());
      final a = await service.getUploadAdConfig(UploadAdRequestModel());
      final b = await service.uploadAd(UploadAdRequestModel());
      expect(a.isLeft(), isTrue);
      expect(b.isLeft(), isTrue);
    });
  });

  group('UploadAdRepoImpl / UploadAdUsecase', () {
    test('repo delegates both methods', () async {
      final s = MockUploadAdService();
      final repo = UploadAdRepoImpl(uploadAdService: s);
      final ok = UploadAdResponseModel();
      final err = Exception('e');
      when(() => s.getUploadAdConfig(any())).thenAnswer((_) async => Right(ok));
      when(() => s.uploadAd(any())).thenAnswer((_) async => Left(err));
      expect(
        (await repo.getUploadAdConfig(
          UploadAdRequestModel(),
        )).getOrElse(() => throw 'x'),
        same(ok),
      );
      expect(
        await repo.uploadAd(UploadAdRequestModel()),
        Left<Exception, BaseModel>(err),
      );
    });

    test('usecase call -> getUploadAdConfig, uploadAd -> uploadAd', () async {
      final r = MockUploadAdRepo();
      final uc = UploadAdUsecase(uploadAdRepo: r);
      final ok = UploadAdResponseModel();
      final err = Exception('e');
      when(() => r.getUploadAdConfig(any())).thenAnswer((_) async => Right(ok));
      when(() => r.uploadAd(any())).thenAnswer((_) async => Left(err));
      final p = UploadAdRequestModel();
      expect((await uc(p)).getOrElse(() => throw 'x'), same(ok));
      expect(await uc.uploadAd(p), Left<Exception, BaseModel>(err));
      verify(() => r.getUploadAdConfig(p)).called(1);
      verify(() => r.uploadAd(p)).called(1);
    });

    test('provider chain resolves', () async {
      final s = MockUploadAdService();
      final ok = UploadAdResponseModel();
      when(() => s.getUploadAdConfig(any())).thenAnswer((_) async => Right(ok));
      final c = makeContainer(
        overrides: [uploadAdServiceProvider.overrideWithValue(s)],
      );
      final r = await c.read(uploadAdUseCaseProvider)(UploadAdRequestModel());
      expect(r.getOrElse(() => throw 'x'), same(ok));
      expect(c.read(uploadAdRepoImplProvider), isA<UploadAdRepoImpl>());
    });
  });

  group('UploadAdController', () {
    test('initial state empty', () {
      final c = makeContainer();
      c.listen(uploadAdControllerProvider, (_, _) {});
      final s = c.read(uploadAdControllerProvider);
      expect(s.packageName, isNull);
      expect(s.imageFile, isNull);
    });

    test('updatePackageName and updateImageFile', () async {
      final c = makeContainer();
      c.listen(uploadAdControllerProvider, (_, _) {});
      final n = c.read(uploadAdControllerProvider.notifier);
      n.updatePackageName('silver');
      expect(c.read(uploadAdControllerProvider).packageName, 'silver');
      final f = File('x.png');
      await n.updateImageFile(f);
      expect(c.read(uploadAdControllerProvider).imageFile, same(f));
      expect(c.read(uploadAdControllerProvider).packageName, 'silver');
    });

    test(
      'updateImageFile(null) keeps the existing file (copyWith quirk)',
      () async {
        final c = makeContainer();
        c.listen(uploadAdControllerProvider, (_, _) {});
        final n = c.read(uploadAdControllerProvider.notifier);
        final f = File('x.png');
        await n.updateImageFile(f);
        await n.updateImageFile(null);
        expect(c.read(uploadAdControllerProvider).imageFile, same(f));
      },
    );
  });
}
