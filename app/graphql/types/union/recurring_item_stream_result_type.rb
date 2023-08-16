class Types::Union::RecurringItemStreamResultType < Types::Union::Base
  possible_types Types::BillType, Types::AutomationType

  def self.resolve_type(object, context)
    if object.is_a?(Automation)
      Types::AutomationType
    elsif object.is_a?(Bill)
      Types::BillType
    end
  end
end
