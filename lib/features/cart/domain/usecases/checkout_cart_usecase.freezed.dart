// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'checkout_cart_usecase.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$OrderReceipt {

 String get orderId; int get itemCount; double get subtotal; double get discountSavings; double get finalTotal; DateTime get createdAt;
/// Create a copy of OrderReceipt
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderReceiptCopyWith<OrderReceipt> get copyWith => _$OrderReceiptCopyWithImpl<OrderReceipt>(this as OrderReceipt, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OrderReceipt;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OrderReceipt&&(identical(other.orderId, _this.orderId) || other.orderId == _this.orderId)&&(identical(other.itemCount, _this.itemCount) || other.itemCount == _this.itemCount)&&(identical(other.subtotal, _this.subtotal) || other.subtotal == _this.subtotal)&&(identical(other.discountSavings, _this.discountSavings) || other.discountSavings == _this.discountSavings)&&(identical(other.finalTotal, _this.finalTotal) || other.finalTotal == _this.finalTotal)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}


@override
int get hashCode {
  final _this = this as OrderReceipt;
  return Object.hash(runtimeType,_this.orderId,_this.itemCount,_this.subtotal,_this.discountSavings,_this.finalTotal,_this.createdAt);
}

@override
String toString() {
  final _this = this as OrderReceipt;
  return 'OrderReceipt(orderId: ${_this.orderId}, itemCount: ${_this.itemCount}, subtotal: ${_this.subtotal}, discountSavings: ${_this.discountSavings}, finalTotal: ${_this.finalTotal}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $OrderReceiptCopyWith<$Res>  {
  factory $OrderReceiptCopyWith(OrderReceipt value, $Res Function(OrderReceipt) _then) = _$OrderReceiptCopyWithImpl;
@useResult
$Res call({
 String orderId, int itemCount, double subtotal, double discountSavings, double finalTotal, DateTime createdAt
});




}
/// @nodoc
class _$OrderReceiptCopyWithImpl<$Res>
    implements $OrderReceiptCopyWith<$Res> {
  _$OrderReceiptCopyWithImpl(this._self, this._then);

  final OrderReceipt _self;
  final $Res Function(OrderReceipt) _then;

/// Create a copy of OrderReceipt
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? orderId = null,Object? itemCount = null,Object? subtotal = null,Object? discountSavings = null,Object? finalTotal = null,Object? createdAt = null,}) {
  return _then(OrderReceipt(
orderId: null == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as String,itemCount: null == itemCount ? _self.itemCount : itemCount // ignore: cast_nullable_to_non_nullable
as int,subtotal: null == subtotal ? _self.subtotal : subtotal // ignore: cast_nullable_to_non_nullable
as double,discountSavings: null == discountSavings ? _self.discountSavings : discountSavings // ignore: cast_nullable_to_non_nullable
as double,finalTotal: null == finalTotal ? _self.finalTotal : finalTotal // ignore: cast_nullable_to_non_nullable
as double,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [OrderReceipt].
extension OrderReceiptPatterns on OrderReceipt {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OrderReceipt value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OrderReceipt() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OrderReceipt value)  $default,){
final _that = this;
switch (_that) {
case _OrderReceipt():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OrderReceipt value)?  $default,){
final _that = this;
switch (_that) {
case _OrderReceipt() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String orderId,  int itemCount,  double subtotal,  double discountSavings,  double finalTotal,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OrderReceipt() when $default != null:
return $default(_that.orderId,_that.itemCount,_that.subtotal,_that.discountSavings,_that.finalTotal,_that.createdAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String orderId,  int itemCount,  double subtotal,  double discountSavings,  double finalTotal,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _OrderReceipt():
return $default(_that.orderId,_that.itemCount,_that.subtotal,_that.discountSavings,_that.finalTotal,_that.createdAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String orderId,  int itemCount,  double subtotal,  double discountSavings,  double finalTotal,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _OrderReceipt() when $default != null:
return $default(_that.orderId,_that.itemCount,_that.subtotal,_that.discountSavings,_that.finalTotal,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc


class _OrderReceipt implements OrderReceipt {
  const _OrderReceipt({required this.orderId, required this.itemCount, required this.subtotal, required this.discountSavings, required this.finalTotal, required this.createdAt});
  

@override final  String orderId;
@override final  int itemCount;
@override final  double subtotal;
@override final  double discountSavings;
@override final  double finalTotal;
@override final  DateTime createdAt;

/// Create a copy of OrderReceipt
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderReceiptCopyWith<_OrderReceipt> get copyWith => __$OrderReceiptCopyWithImpl<_OrderReceipt>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OrderReceipt&&(identical(other.orderId, orderId) || other.orderId == orderId)&&(identical(other.itemCount, itemCount) || other.itemCount == itemCount)&&(identical(other.subtotal, subtotal) || other.subtotal == subtotal)&&(identical(other.discountSavings, discountSavings) || other.discountSavings == discountSavings)&&(identical(other.finalTotal, finalTotal) || other.finalTotal == finalTotal)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,orderId,itemCount,subtotal,discountSavings,finalTotal,createdAt);
}

@override
String toString() {
    return 'OrderReceipt(orderId: $orderId, itemCount: $itemCount, subtotal: $subtotal, discountSavings: $discountSavings, finalTotal: $finalTotal, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$OrderReceiptCopyWith<$Res> implements $OrderReceiptCopyWith<$Res> {
  factory _$OrderReceiptCopyWith(_OrderReceipt value, $Res Function(_OrderReceipt) _then) = __$OrderReceiptCopyWithImpl;
@override @useResult
$Res call({
 String orderId, int itemCount, double subtotal, double discountSavings, double finalTotal, DateTime createdAt
});




}
/// @nodoc
class __$OrderReceiptCopyWithImpl<$Res>
    implements _$OrderReceiptCopyWith<$Res> {
  __$OrderReceiptCopyWithImpl(this._self, this._then);

  final _OrderReceipt _self;
  final $Res Function(_OrderReceipt) _then;

/// Create a copy of OrderReceipt
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? orderId = null,Object? itemCount = null,Object? subtotal = null,Object? discountSavings = null,Object? finalTotal = null,Object? createdAt = null,}) {
  return _then(_OrderReceipt(
orderId: null == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as String,itemCount: null == itemCount ? _self.itemCount : itemCount // ignore: cast_nullable_to_non_nullable
as int,subtotal: null == subtotal ? _self.subtotal : subtotal // ignore: cast_nullable_to_non_nullable
as double,discountSavings: null == discountSavings ? _self.discountSavings : discountSavings // ignore: cast_nullable_to_non_nullable
as double,finalTotal: null == finalTotal ? _self.finalTotal : finalTotal // ignore: cast_nullable_to_non_nullable
as double,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
