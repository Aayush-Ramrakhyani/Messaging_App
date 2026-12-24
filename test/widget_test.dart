// Vibe — Widget & Theme Tests
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/mycustombutton.dart';
import 'package:my_project1/Custom_Widget/textfield.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_chat_widgets.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/commentsscreen.dart';
import 'package:my_project1/privacy_safety_screen.dart';
import 'package:my_project1/services/vibe_service.dart';
import 'package:my_project1/stories_screen.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('VibeService.conversationId is symmetric for any two user IDs', () {
    expect(
      VibeService.conversationId('user_b', 'user_a'),
      equals(VibeService.conversationId('user_a', 'user_b')),
    );
    expect(VibeService.conversationId('u1', 'u2'), 'u1_u2');
  });

  test('VibeThemeColors produces distinct light and dark tokens per palette', () {
    for (final palette in VibePalette.values) {
      final lightVibe = VibeThemeColors.from(palette, isDark: false);
      final darkVibe = VibeThemeColors.from(palette, isDark: true);

      expect(lightVibe.palette, palette);
      expect(darkVibe.palette, palette);
      expect(lightVibe.scaffoldBg, AppColors.bgLight);
      expect(darkVibe.scaffoldBg, AppColors.bgDark);
      expect(lightVibe.textPrimary, isNot(equals(darkVibe.textPrimary)));
    }
  });

  testWidgets('AppTheme registers VibeThemeColors for every VibePalette',
      (WidgetTester tester) async {
    for (final palette in VibePalette.values) {
      final light = AppTheme.lightFor(palette);
      final dark = AppTheme.darkFor(palette);
      expect(light.extension<VibeThemeColors>()?.palette, palette);
      expect(dark.extension<VibeThemeColors>()?.palette, palette);
    }
    await tester.pump();
  });

  testWidgets('Vibe3DFlipCard flips between front and back widgets',
      (WidgetTester tester) async {
    bool flipped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightFor(VibePalette.bronze),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                Vibe3DFlipCard(
                  isFlipped: flipped,
                  front: const Text('FRONT_FACE'),
                  back: const Text('BACK_FACE'),
                ),
                ElevatedButton(
                  onPressed: () => setState(() => flipped = !flipped),
                  child: const Text('Flip'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('FRONT_FACE'), findsOneWidget);
    expect(find.text('BACK_FACE'), findsNothing);

    await tester.tap(find.text('Flip'));
    await tester.pumpAndSettle();

    expect(find.text('FRONT_FACE'), findsNothing);
    expect(find.text('BACK_FACE'), findsOneWidget);
  });

  testWidgets('GradientButton triggers onPressed and disables during loading',
      (WidgetTester tester) async {
    int taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkFor(VibePalette.honey),
        home: Scaffold(
          body: Column(
            children: [
              GradientButton(
                text: 'Send Message',
                onPressed: () => taps++,
              ),
              const GradientButton(
                text: 'Loading',
                isLoading: true,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Send Message'));
    await tester.pump();
    expect(taps, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('VibeHeader, VibeEmptyState, and VibeAvatar render in dark mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkFor(VibePalette.obsidian),
        home: const Scaffold(
          body: Column(
            children: [
              VibeHeader(title: 'Messages', showBack: false),
              VibeAvatar(
                imageUrl: '',
                name: 'Aayush',
                showRing: true,
                isOnline: true,
              ),
              VibeEmptyState(
                icon: Icons.waves_rounded,
                title: 'All caught up',
                subtitle: 'No pending requests',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('All caught up'), findsOneWidget);
    expect(find.text('No pending requests'), findsOneWidget);
  });

  testWidgets('3D emblem, tilt card, swipe card, and aurora glass render cleanly',
      (WidgetTester tester) async {
    bool accepted = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkFor(VibePalette.solar),
        home: Scaffold(
          body: AuroraBackground(
            animate: false,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Vibe3DEmblem(size: 64),
                  const SizedBox(height: 12),
                  const Vibe3DTiltCard(
                    child: GlassContainer(
                      padding: EdgeInsets.all(12),
                      child: Text('Tilt Glass'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 240,
                    height: 90,
                    child: Vibe3DSwipeCard(
                      onAccept: () => accepted = true,
                      onDecline: () {},
                      child: const Card(child: Center(child: Text('Swipe Me'))),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Tilt Glass'), findsOneWidget);
    expect(find.text('Swipe Me'), findsOneWidget);

    await tester.drag(find.text('Swipe Me'), const Offset(180, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(accepted, isTrue);
  });

  testWidgets('SwipeToReplyWrapper and ReplyComposerBanner trigger reply flow',
      (WidgetTester tester) async {
    bool replied = false;
    bool cancelled = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightFor(VibePalette.solar),
        home: Scaffold(
          body: Column(
            children: [
              SwipeToReplyWrapper(
                onReply: () => replied = true,
                child: const ListTile(title: Text('Drag right to reply')),
              ),
              ReplyComposerBanner(
                target: const ChatReplyTarget(
                  id: 'm1',
                  senderName: 'Alex',
                  previewText: 'Meet at 5?',
                ),
                onCancel: () => cancelled = true,
              ),
              const QuotedReplyBlock(
                senderName: 'Alex',
                text: 'Meet at 5?',
                isSentBubble: true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Replying to Alex'), findsOneWidget);
    expect(find.text('Meet at 5?'), findsNWidgets(2));

    await tester.drag(find.text('Drag right to reply'), const Offset(90, 0));
    await tester.pumpAndSettle();
    expect(replied, isTrue);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(cancelled, isTrue);
  });

  testWidgets('ChatSearchBar and HighlightedMessageText filter and highlight',
      (WidgetTester tester) async {
    final searchCtrl = TextEditingController(text: 'lunch');
    bool closed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkFor(VibePalette.solar),
        home: Scaffold(
          body: Column(
            children: [
              ChatSearchBar(
                controller: searchCtrl,
                matchCount: 3,
                onClose: () => closed = true,
              ),
              const HighlightedMessageText(
                text: 'Want to grab lunch today?',
                query: 'lunch',
                style: TextStyle(fontSize: 14),
                isSentBubble: false,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('3'), findsOneWidget);
    expect(find.byType(RichText), findsWidgets);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(closed, isTrue);
    searchCtrl.dispose();
  });

  testWidgets('CreateStoryScreen toggles Photo/Text mode and AppTextField supports multiline Bio',
      (WidgetTester tester) async {
    final bioCtrl = TextEditingController(text: 'Design & coffee');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightFor(VibePalette.solar),
        home: const CreateStoryScreen(
          uid: 'u1',
          username: 'Alex',
          profilePic: '',
        ),
      ),
    );

    expect(find.text('New Story'), findsOneWidget);
    expect(find.text('Visible to friends for 24 hours'), findsOneWidget);
    expect(find.text('Text'), findsOneWidget);
    expect(storyCardGradients.length, 4);

    await tester.tap(find.text('Text'));
    await tester.pump();
    expect(find.text('Photo'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkFor(VibePalette.obsidian),
        home: Scaffold(
          body: AppTextField(
            controller: bioCtrl,
            hintText: 'Bio (tell friends about yourself)',
            prefixIcon: Icons.info_outline_rounded,
            maxLines: 3,
          ),
        ),
      ),
    );

    expect(find.text('Design & coffee'), findsOneWidget);
    bioCtrl.dispose();
  });

  testWidgets('SharedPostBubble renders forwarded post author and caption cleanly',
      (WidgetTester tester) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightFor(VibePalette.solar),
        home: Scaffold(
          body: Column(
            children: [
              SharedPostBubble(
                authorName: 'Maya',
                caption: 'Sunset over the dunes',
                imageUrl: '',
                isSentBubble: true,
                onTapImage: () => tapped = true,
              ),
              const SharedPostBubble(
                authorName: '',
                caption: 'Morning espresso',
                imageUrl: '',
                isSentBubble: false,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Post by Maya'), findsOneWidget);
    expect(find.text('Sunset over the dunes'), findsOneWidget);
    expect(find.text('Shared post'), findsOneWidget);
    expect(find.text('Morning espresso'), findsOneWidget);
    expect(tapped, isFalse);
  });

  test('resolvePostImages supports multi-photo arrays and legacy single postpic',
      () {
    expect(
      resolvePostImages({
        'postPics': ['https://a.com/1.jpg', 'https://a.com/2.jpg'],
        'postpic': 'https://a.com/1.jpg',
      }),
      ['https://a.com/1.jpg', 'https://a.com/2.jpg'],
    );
    expect(
      resolvePostImages({'postpic': 'https://a.com/only.jpg'}),
      ['https://a.com/only.jpg'],
    );
    expect(resolvePostImages({}), isEmpty);
  });

  testWidgets('PostPhotoCarousel swipes pages and FeedFilterBar toggles filter',
      (WidgetTester tester) async {
    bool friendsOnly = false;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          theme: AppTheme.lightFor(VibePalette.solar),
          home: Scaffold(
            body: Column(
              children: [
                FeedFilterBar(
                  friendsOnly: friendsOnly,
                  friendCount: 4,
                  onChanged: (v) => setState(() => friendsOnly = v),
                ),
                PostPhotoCarousel(
                  images: const ['img_1', 'img_2', 'img_3'],
                  height: 200,
                  imageBuilder: (_, url) => Container(
                    color: const Color(0xFFD97706),
                    alignment: Alignment.center,
                    child: Text(url),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('All Posts'), findsOneWidget);
    expect(find.text('Friends Only (4)'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('img_1'), findsOneWidget);

    await tester.tap(find.text('Friends Only (4)'));
    await tester.pump();
    expect(friendsOnly, isTrue);

    await tester.drag(find.byType(PageView), const Offset(-550, 0));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text('img_2'), findsOneWidget);
  });

  test('groupCommentsIntoThreads attaches replies under parent comments', () {
    final grouped = groupCommentsIntoThreads(const [
      CommentEntry(
          id: 'c1', uid: 'u1', username: 'Ava', profilePic: '', text: 'Nice!'),
      CommentEntry(
          id: 'c2',
          uid: 'u2',
          username: 'Ben',
          profilePic: '',
          text: 'Thanks!',
          parentId: 'c1',
          replyToUsername: 'Ava'),
      CommentEntry(
          id: 'c3',
          uid: 'u3',
          username: 'Kai',
          profilePic: '',
          text: 'Standalone',
          parentId: 'deleted_parent'),
    ]);

    expect(grouped.length, 2);
    expect(grouped[0].root.id, 'c1');
    expect(grouped[0].replies.map((r) => r.id).toList(), ['c2']);
    expect(grouped[1].root.id, 'c3');
    expect(grouped[1].replies, isEmpty);
  });

  testWidgets('CommentTile triggers like and reply callbacks for comments & replies',
      (WidgetTester tester) async {
    bool liked = false;
    bool replied = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightFor(VibePalette.solar),
        home: Scaffold(
          body: Column(
            children: [
              CommentTile(
                entry: const CommentEntry(
                  id: 'c1',
                  uid: 'u1',
                  username: 'Ava',
                  profilePic: '',
                  text: 'Love this view!',
                  likes: ['u2', 'u3'],
                ),
                isReply: false,
                isLiked: true,
                onLike: () => liked = true,
                onReply: () => replied = true,
              ),
              CommentTile(
                entry: const CommentEntry(
                  id: 'r1',
                  uid: 'u2',
                  username: 'Ben',
                  profilePic: '',
                  text: 'Same here!',
                  parentId: 'c1',
                  replyToUsername: 'Ava',
                ),
                isReply: true,
                isLiked: false,
                onLike: () {},
                onReply: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Love this view!', findRichText: true), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(
      find.textContaining('Same here!', findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.text('2'));
    await tester.pump();
    expect(liked, isTrue);

    await tester.tap(find.text('Reply').first);
    await tester.pump();
    expect(replied, isTrue);
  });

  testWidgets(
      'PrivacyAudienceSelector, confirmBlockUserDialog, and showReportSheet render cleanly',
      (WidgetTester tester) async {
    String selected = 'everyone';
    bool? blockDialogResult;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          theme: AppTheme.lightFor(VibePalette.solar),
          home: Scaffold(
            body: Builder(
              builder: (innerCtx) => Column(
                children: [
                  PrivacyAudienceSelector(
                    value: selected,
                    onChanged: (v) => setState(() => selected = v),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      blockDialogResult = await confirmBlockUserDialog(
                        innerCtx,
                        targetName: 'Alex',
                      );
                    },
                    child: const Text('Open Block'),
                  ),
                  ElevatedButton(
                    onPressed: () => showReportSheet(
                      innerCtx,
                      reportedBy: 'u1',
                      targetType: 'post',
                      targetId: 'p1',
                      targetOwnerId: 'u2',
                      targetLabel: 'Alex',
                    ),
                    child: const Text('Open Report'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Everyone'), findsOneWidget);
    expect(find.text('Friends Only'), findsOneWidget);
    await tester.tap(find.text('Friends Only'));
    await tester.pump();
    expect(selected, 'friends');

    await tester.tap(find.text('Open Block'));
    await tester.pumpAndSettle();
    expect(find.text('Block Alex?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(blockDialogResult, isFalse);

    await tester.tap(find.text('Open Report'));
    await tester.pumpAndSettle();
    expect(find.text('Report post by Alex'), findsOneWidget);
    expect(find.text('Spam or scam'), findsOneWidget);
  });
}
