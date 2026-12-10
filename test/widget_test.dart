import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:savefood/features/authentication/login_screen.dart';
import 'package:savefood/features/merchant/merchant_food_form_screen.dart';
import 'package:savefood/main.dart';
import 'package:savefood/shared/models/food_model.dart';
import 'package:savefood/shared/widgets/food_card.dart';
import 'package:savefood/shared/widgets/sf_button.dart';
import 'package:savefood/shared/widgets/sf_text_field.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('SaveFood app smoke test renders splash screen cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SaveFoodApp());
    expect(find.text('SaveFood'), findsOneWidget);
    expect(find.text('Save Food, Save Future.'), findsOneWidget);
  });

  testWidgets('FoodCard displays name, merchant, prices, discount, and stock',
      (WidgetTester tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 220,
            child: FoodCard(
              name: 'Croissant Pack',
              merchantName: 'Rafi Bakery',
              originalPrice: 50000,
              discountedPrice: 20000,
              discountPercentage: 60,
              stock: 2,
              pickupTimeLeft: '3h left',
              onTap: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Croissant Pack'), findsOneWidget);
    expect(find.text('Rafi Bakery'), findsOneWidget);
    expect(find.text('-60%'), findsOneWidget);
    expect(find.text('Rp 20.000'), findsOneWidget);
    expect(find.text('Rp 50.000'), findsOneWidget);
    expect(find.text('2 left'), findsOneWidget);
    expect(find.text('3h left'), findsOneWidget);

    await tester.tap(find.byType(FoodCard));
    expect(tapped, isTrue);
  });

  testWidgets('SfButton shows loading indicator when isLoading is true',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SfButton(
            text: 'Save',
            isLoading: true,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Save'), findsNothing);
  });

  testWidgets('SfTextField displays label and hintText',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SfTextField(
            label: 'Email',
            hintText: 'Enter your email',
          ),
        ),
      ),
    );

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Enter your email'), findsOneWidget);
  });

  testWidgets('LoginScreen validates empty fields on submit',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginScreen(),
      ),
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('MerchantFoodFormScreen allows typing and opening date picker even with past deadline',
      (WidgetTester tester) async {
    final expiredFood = FoodListingModel(
      id: 1,
      merchantId: 2,
      categoryId: 1,
      name: 'Old Bread',
      description: 'Old description',
      originalPrice: 30000,
      discountedPrice: 15000,
      stock: 5,
      pickupDeadline: DateTime.now().subtract(const Duration(days: 2)),
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MerchantFoodFormScreen(food: expiredFood),
      ),
    );
    await tester.pumpAndSettle();

    // Verify fields accept text input
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Old Bread'),
      'Fresh Croissant',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Old description'),
      'Warm butter croissant',
    );
    expect(find.text('Fresh Croissant'), findsOneWidget);
    expect(find.text('Warm butter croissant'), findsOneWidget);

    // Scroll down to deadline picker and open date picker
    final calendarIcon = find.byIcon(Icons.edit_calendar);
    await tester.ensureVisible(calendarIcon);
    await tester.tap(calendarIcon);
    await tester.pumpAndSettle();

    // DatePicker dialog must appear cleanly without assertion error
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}
