class Types::Union::TransferSource < Types::Union::Base
  description 'An object that spawned a Transfer'
  possible_types Types::PaydayInstanceType

  def self.resolve_type(object, context)
    Types::PaydayInstanceType if object.is_a? AutomationInstance
  end
end
