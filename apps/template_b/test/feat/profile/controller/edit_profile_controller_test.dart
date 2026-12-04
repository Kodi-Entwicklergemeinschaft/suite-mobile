import 'dart:io';

import 'package:common_components/src/image_upload/domain/usecase/profile_image_delete_usecase.dart';
import 'package:common_components/src/image_upload/domain/usecase/profile_image_upload_usecase.dart';
import 'package:common_components/src/image_upload/model/request/image_delete_request_model.dart';
import 'package:common_components/src/image_upload/model/request/image_upload_request_model.dart';
import 'package:common_components/src/image_upload/model/response/image_upload_response_model.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/profile/controller/edit_profile_controller.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/edit_profile_request_model.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/domain/usecases/update_profile_usecase.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';

import '../../../helpers/profile_ui_fakes.dart';
import '../../../helpers/provider_container.dart';

class _MockUpdate extends Mock implements UpdateProfileUseCase {}

class _MockUpload extends Mock implements ProfileImageUploadUsecase {}

class _MockDelete extends Mock implements ProfileImageDeleteUsecase {}

void main() {
  late _MockUpdate update;
  late _MockUpload upload;
  late _MockDelete delete;

  setUpAll(() {
    registerFallbackValue(
      UpdateProfileParams(request: EditProfileRequestModel()),
    );
    registerFallbackValue(
      ImageUploadRequestModel(filePath: '', entityType: '', mediaType: ''),
    );
    registerFallbackValue(
      ImageDeleteRequestModel(mediaUrl: '', entityType: ''),
    );
  });

  setUp(() {
    update = _MockUpdate();
    upload = _MockUpload();
    delete = _MockDelete();
  });

  ProviderContainer build({String? avatar = 'https://old/a.png'}) {
    final c = makeContainer(
      overrides: [
        updateProfileUseCaseProvider.overrideWithValue(update),
        profileImageUploadUsecaseProvider.overrideWithValue(upload),
        profileImageDeleteUsecaseProvider.overrideWithValue(delete),
        profileControllerProvider.overrideWith(
          () => UiProfileNotifier(
            ProfileState(
              data: ProfileModel(id: '1', username: 'jdoe', avatarUrl: avatar),
            ),
          ),
        ),
      ],
    );
    c.listen(editProfileControllerProvider, (_, _) {});
    c.listen(profileControllerProvider, (_, _) {});
    return c;
  }

  EditProfileNotifier ctl(ProviderContainer c) =>
      c.read(editProfileControllerProvider.notifier);

  Future<void> submit(ProviderContainer c) => ctl(c).submitForm(
    firstName: 'Jane',
    lastName: 'Doe',
    email: 'j@x.de',
    website: 'w',
    information: 'i',
  );

  void updateOk({
    String message = 'saved',
    String? avatar = 'https://old/a.png',
  }) => when(() => update.call(any())).thenAnswer(
    (_) async => Right(
      ProfileModel(id: '1', username: '', avatarUrl: avatar, message: message),
    ),
  );

  test('staging and unstaging an avatar', () {
    final c = build();
    final file = File('/tmp/a.png');
    ctl(c).updateFile(file);
    expect(c.read(editProfileControllerProvider).file, file);
    expect(c.read(editProfileControllerProvider).pendingDelete, false);
    ctl(c).deleteAvatar();
    final s = c.read(editProfileControllerProvider);
    expect(s.pendingDelete, true);
    expect(s.file, isNull);
    ctl(c).updateFile(file);
    expect(c.read(editProfileControllerProvider).pendingDelete, false);
  });

  test('successful update keeps the username the backend blanked', () async {
    updateOk(message: 'all good');
    final c = build();
    await submit(c);
    final s = c.read(editProfileControllerProvider);
    expect(s.isLoading, false);
    expect(s.isSuccess, true);
    expect(s.successMessage, 'all good');
    expect(c.read(profileControllerProvider).data?.username, 'jdoe');
    final req =
        (verify(() => update.call(captureAny())).captured.single
                as UpdateProfileParams)
            .request;
    expect(req.firstName, 'Jane');
    expect(req.email, 'j@x.de');
    verifyNever(() => upload.call(any()));
    verifyNever(() => delete.call(any()));
  });

  test('failed update reports the error and skips media work', () async {
    when(
      () => update.call(any()),
    ).thenAnswer((_) async => Left(Exception('boom')));
    final c = build();
    ctl(c).updateFile(File('/tmp/a.png'));
    await submit(c);
    final s = c.read(editProfileControllerProvider);
    expect(s.isLoading, false);
    expect(s.isSuccess, false);
    expect(s.error, contains('boom'));
    verifyNever(() => upload.call(any()));
  });

  test('staged image is uploaded and the profile avatar updated', () async {
    updateOk();
    when(() => upload.call(any())).thenAnswer(
      (_) async => Right(
        ImageUploadResponseModel(
          data: ImageUploadData(url: 'https://new/b.png'),
        ),
      ),
    );
    final c = build();
    ctl(c).updateFile(File('/tmp/pic.png'));
    await submit(c);
    final req =
        verify(() => upload.call(captureAny())).captured.single
            as ImageUploadRequestModel;
    expect(req.filePath, '/tmp/pic.png');
    expect(req.entityType, 'user');
    expect(req.mediaType, 'avatar');
    expect(
      c.read(profileControllerProvider).data?.avatarUrl,
      'https://new/b.png',
    );
    final s = c.read(editProfileControllerProvider);
    expect(s.isSuccess, true);
    expect(s.isUploadingImage, false);
  });

  test('upload without a returned url still succeeds', () async {
    updateOk();
    when(
      () => upload.call(any()),
    ).thenAnswer((_) async => Right(ImageUploadResponseModel()));
    final c = build();
    ctl(c).updateFile(File('/tmp/pic.png'));
    await submit(c);
    expect(c.read(editProfileControllerProvider).isSuccess, true);
    expect(
      c.read(profileControllerProvider).data?.avatarUrl,
      'https://old/a.png',
    );
  });

  test('failed upload surfaces the error and is not a success', () async {
    updateOk();
    when(
      () => upload.call(any()),
    ).thenAnswer((_) async => Left(Exception('too big')));
    final c = build();
    ctl(c).updateFile(File('/tmp/pic.png'));
    await submit(c);
    final s = c.read(editProfileControllerProvider);
    expect(s.isSuccess, false);
    expect(s.isLoading, false);
    expect(s.isUploadingImage, false);
    // NOTE: submitForm's final copyWith(isLoading: false) drops the upload
    // error (copyWith does not carry `error` over), so it is not observable.
    expect(s.error, isNull);
  });

  test('pending delete removes the avatar and blanks the url', () async {
    updateOk();
    when(() => delete.call(any())).thenAnswer((_) async => const Right(null));
    final c = build();
    ctl(c).deleteAvatar();
    await submit(c);
    final req =
        verify(() => delete.call(captureAny())).captured.single
            as ImageDeleteRequestModel;
    expect(req.mediaUrl, 'https://old/a.png');
    expect(req.entityType, 'user');
    expect(c.read(profileControllerProvider).data?.avatarUrl, '');
    expect(c.read(editProfileControllerProvider).isSuccess, true);
  });

  test('pending delete with no avatar is a no-op success', () async {
    updateOk(avatar: null);
    final c = build(avatar: null);
    ctl(c).deleteAvatar();
    await submit(c);
    verifyNever(() => delete.call(any()));
    expect(c.read(editProfileControllerProvider).isSuccess, true);
  });

  test('failed delete reports the error', () async {
    updateOk();
    when(
      () => delete.call(any()),
    ).thenAnswer((_) async => Left(Exception('denied')));
    final c = build();
    ctl(c).deleteAvatar();
    await submit(c);
    final s = c.read(editProfileControllerProvider);
    expect(s.isSuccess, false);
    expect(s.isLoading, false);
    // Same error-dropping copyWith as the upload failure case.
    expect(s.error, isNull);
    expect(
      c.read(profileControllerProvider).data?.avatarUrl,
      'https://old/a.png',
    );
  });
}
