
import 'package:flutter_test/flutter_test.dart';
import 'package:hospital_queue/main.dart';

void main() {
  testWidgets('MyTicket displays splash screen then role selection',
          (WidgetTester tester) async {
        await tester.pumpWidget(const MyTicketApp());

        // Vérifier l'écran de démarrage
        expect(find.text('MyTicket'), findsOneWidget);
        expect(find.text('Votre santé, notre priorité'), findsOneWidget);

        // Attendre la navigation vers la page d'accueil
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // Vérifier les deux espaces
        expect(find.text('Espace Patient'), findsOneWidget);
        expect(find.text('Espace Administration'), findsOneWidget);
      });
}
