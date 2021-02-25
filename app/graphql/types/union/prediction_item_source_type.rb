class Types::Union::PredictionItemSourceType < Types::Union::Base
  possible_types Types::BillPaymentType,
                 Types::TransactionType,
                 Types::TransferType,
                 Types::CheckDepositType

  def self.resolve_type(object, context)
    if object.is_a?(Tran)
      Types::TransactionType
    elsif object.is_a?(BillPayment)
      Types::BillPaymentType
    elsif object.is_a?(Transfer)
      Types::TransferType
    elsif object.is_a?(CheckDeposit)
      Types::CheckDepositType
    end
  end
end
