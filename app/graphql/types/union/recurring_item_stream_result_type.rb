class Types::Union::RecurringItemStreamResultType < Types::Union::Base
  possible_types Types::BillType, Types::PaycheckType

  def self.resolve_type(object, context)
    if object.is_a?(Paycheck)
      Types::PaycheckType
    elsif object.is_a?(Bill)
      Types::BillType
    end
  end
end
