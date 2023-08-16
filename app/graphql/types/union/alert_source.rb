class Types::Union::AlertSource < Types::Union::Base
  description 'Objects that originated the alert'
  possible_types Types::AccountType,
                 Types::GoalType,
                 Types::UserType,
                 Types::InvitationType,
                 Types::TransactionType,
                 Types::ConversationType,
                 Types::TransferType,
                 Types::CheckDepositType,
                 Types::BillType,
                 Types::BillPaymentType,
                 Types::BillReserveType,
                 Types::CardType,
                 Types::PaydayInstanceType

  def self.resolve_type(object, context)
    if object.is_a? Account
      Types::AccountType
    elsif object.is_a? Goal
      Types::GoalType
    elsif object.is_a? User
      Types::UserType
    elsif object.is_a? Invitation
      Types::InvitationType
    elsif object.is_a? Tran
      Types::TransactionType
    elsif object.is_a? Conversation
      Types::ConversationType
    elsif object.is_a? Transfer
      Types::TransferType
    elsif object.is_a? CheckDeposit
      Types::CheckDepositType
    elsif object.is_a? Bill
      Types::BillType
    elsif object.is_a? BillPayment
      Types::BillPaymentType
    elsif object.is_a? BillReserve
      Types::BillReserveType
    elsif object.is_a? Card
      Types::CardType
    elsif object.is_a? AutomationInstance
      Types::PaydayInstanceType # has to be this or it breaks mobile apps
    end
  end
end
