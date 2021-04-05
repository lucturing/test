class Types::Union::PaySomeoneType < Types::Union::Base
  description 'Objects are from the PaySomeone featureset'
  possible_types Types::BillPaymentType, Types::TransferType

  def self.resolve_type(object, context)
    if object.is_a? BillPayment
      Types::BillPaymentType
    elsif object.is_a? Transfer
      Types::TransferType
    end
  end
end
