/// Base domain exception for user-safe Bahasa Indonesia error reporting.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class ValidationException extends AppException {
  const ValidationException(super.message, {super.code});
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Anda tidak memiliki izin untuk melakukan tindakan ini.',
  ]) : super(code: 'UNAUTHORIZED');
}

class AuthenticationException extends AppException {
  const AuthenticationException(super.message, {super.code});
}

class InsufficientStockException extends AppException {
  const InsufficientStockException(super.message)
    : super(code: 'INSUFFICIENT_STOCK');
}

class NotFoundException extends AppException {
  const NotFoundException(super.message) : super(code: 'NOT_FOUND');
}

class DuplicateCheckoutException extends AppException {
  const DuplicateCheckoutException([
    super.message = 'Transaksi ini sudah diproses sebelumnya.',
    this.existingInvoiceNumber,
  ]) : super(code: 'DUPLICATE_CHECKOUT');

  final String? existingInvoiceNumber;
}

class DatabaseOperationException extends AppException {
  const DatabaseOperationException(super.message)
    : super(code: 'DATABASE_ERROR');
}
