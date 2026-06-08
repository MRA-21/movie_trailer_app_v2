import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_trailer_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await dotenv.load(fileName: '.env');
  });

  testWidgets('Cinema app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CinemaApp());
    expect(find.text('CINEMA'), findsOneWidget);
  });
}
