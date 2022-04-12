class Types::Union::BillSourceType < Types::Union::Base
  description 'Objects that originated a bill'
  possible_types Types::TransactionType,
                 Types::ExternalAccountType,
                 Types::TransferType

  def self.resolve_type(object, context)
    if object.is_a? Tran
      Types::TransactionType
    elsif object.is_a? ExternalAccount
      Types::ExternalAccountType
    elsif object.is_a? Transfer
      Types::TransferType
    end
  end
end
