import 'package:clean_architecture/core/error/app_failure.dart';
import 'package:clean_architecture/features/cart/domain/entities/cart.dart';
import 'package:clean_architecture/features/cart/domain/entities/cart_item.dart';
import 'package:clean_architecture/features/cart/domain/repositories/cart_repository.dart';
import 'package:clean_architecture/features/cart/domain/usecases/checkout_cart_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockCartRepository extends Mock implements CartRepository {}

void main() {
  late MockCartRepository mockRepo;
  late CheckoutCartUseCase useCase;

  setUp(() {
    mockRepo = MockCartRepository();
    useCase = CheckoutCartUseCase(mockRepo);
  });

  test('throws ValidationFailure when cart is empty', () async {
    final emptyCart = Cart.empty(1);

    expect(
      () => useCase.execute(emptyCart),
      throwsA(isA<ValidationFailure>()),
    );
    verifyNever(() => mockRepo.clearCart(userId: any(named: 'userId')));
  });

  test('calculates receipt totals and clears cart on checkout', () async {
    final cart = Cart.fromItems(
      id: 10,
      userId: 1,
      items: const [
        CartItem(
          productId: 1,
          title: 'Mascara',
          price: 50,
          quantity: 2,
          total: 100,
          discountPercentage: 10,
          discountedTotal: 90,
          thumbnail: '',
        ),
      ],
    );

    when(() => mockRepo.clearCart(userId: 1))
        .thenAnswer((_) async => Cart.empty(1));

    final receipt = await useCase.execute(cart);

    expect(receipt.orderId, startsWith('ORD-'));
    expect(receipt.itemCount, 2);
    expect(receipt.subtotal, 100);
    expect(receipt.discountSavings, 10);
    expect(receipt.finalTotal, 90);
    verify(() => mockRepo.clearCart(userId: 1)).called(1);
  });
}
