import '../../data/models/transfer_model.dart';

sealed class TransferState {
  const TransferState();
}

final class TransferInitial extends TransferState {
  const TransferInitial();
}

final class TransferLoading extends TransferState {
  const TransferLoading();
}

final class TransferLoaded extends TransferState {
  const TransferLoaded(this.transfers);

  final List<TransferRecord> transfers;
}

final class TransferError extends TransferState {
  const TransferError(this.message);

  final String message;
}
