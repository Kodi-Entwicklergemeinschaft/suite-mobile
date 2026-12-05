import 'package:common_components/common_components.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/data/models/vote_response_model.dart';
import 'package:template_b/feat/listing/data/repositories/listing_repository_impl.dart';
import 'package:template_b/feat/listing/domain/repositories/listing_repository.dart';
import 'package:template_b/feat/listing/presentation/widgets/contact_info_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_poll_widget.dart';

import '../../../../helpers/profile_l10n.dart';

class MockListingRepository extends Mock implements ListingRepository {}

void main() {
  group('ContactInfoWidget', () {
    testWidgets('hidden without contact info', (tester) async {
      await tester.pumpAppL10n(
        ContactInfoWidget(listing: ListingModel(id: '1')),
      );
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('shows phone, email and website rows', (tester) async {
      await tester.pumpAppL10n(
        ContactInfoWidget(
          listing: ListingModel(
            contactPhone: '+49 123',
            contactEmail: 'a@b.de',
            website: 'https://site.de',
          ),
        ),
      );
      expect(find.text('+49 123'), findsOneWidget);
      expect(find.text('a@b.de'), findsOneWidget);
      expect(find.text('https://site.de'), findsOneWidget);
      expect(find.byIcon(Icons.phone), findsOneWidget);
      expect(find.byIcon(Icons.email), findsOneWidget);
      expect(find.byIcon(Icons.language), findsOneWidget);
    });

    testWidgets('falls back to sourceUrl when website is empty', (
      tester,
    ) async {
      await tester.pumpAppL10n(
        ContactInfoWidget(
          listing: ListingModel(website: '', sourceUrl: 'https://src.de'),
        ),
      );
      expect(find.text('https://src.de'), findsOneWidget);
      expect(find.byIcon(Icons.phone), findsNothing);
    });
  });

  group('ListingPollWidget', () {
    late MockListingRepository repo;
    List<Override> overrides() => [
      listingRepositoryProvider.overrideWithValue(repo),
    ];

    setUp(() {
      repo = MockListingRepository();
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'L')));
      when(
        () => repo.castVote(any(), any()),
      ).thenAnswer((_) async => Right(VoteResponseModel()));
      when(
        () => repo.retractVote(any()),
      ).thenAnswer((_) async => Right(VoteResponseModel()));
    });

    Widget poll(List<PollOptionModel> opts) =>
        ListingPollWidget(listingId: 'L', pollOptions: opts);

    testWidgets('renders nothing without options', (tester) async {
      await tester.pumpAppL10n(poll(const []), overrides: overrides());
      expect(find.byType(GestureDetector), findsNothing);
    });

    testWidgets('renders titles and vote counts', (tester) async {
      await tester.pumpAppL10n(
        poll(const [
          PollOptionModel(id: 'a', title: 'Yes', voteCount: 3),
          PollOptionModel(id: 'b', title: 'No'),
        ]),
        overrides: overrides(),
      );
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('No'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('tapping an unselected option casts a vote', (tester) async {
      await tester.pumpAppL10n(
        poll(const [PollOptionModel(id: 'a', title: 'Yes', voteCount: 1)]),
        overrides: overrides(),
      );
      await tester.tap(find.text('Yes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      verify(() => repo.castVote('L', 'a')).called(1);
      verifyNever(() => repo.retractVote(any()));
      // dismiss any pending snackbar timers
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });

    testWidgets('tapping the selected option retracts the vote', (
      tester,
    ) async {
      await tester.pumpAppL10n(
        poll(const [
          PollOptionModel(id: 'a', title: 'Yes', voteCount: 1, votedByMe: true),
        ]),
        overrides: overrides(),
      );
      await tester.tap(find.text('Yes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      verify(() => repo.retractVote('L')).called(1);
      verifyNever(() => repo.castVote(any(), any()));
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });

    testWidgets('option without id is not tappable', (tester) async {
      await tester.pumpAppL10n(
        poll(const [PollOptionModel(title: 'NoId')]),
        overrides: overrides(),
      );
      await tester.tap(find.text('NoId'));
      await tester.pump();
      verifyNever(() => repo.castVote(any(), any()));
    });
  });
}
