import 'package:flutter_riverpod/flutter_riverpod.dart';

extension AsyncValueNullableExtension<T> on AsyncValue<T?> {
  T? get valueOrNull {
    return maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
  }
}