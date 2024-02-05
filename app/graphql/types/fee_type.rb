module Types
  class FeeType < BaseObject
    field :id, String, null: true, description: 'The fee name'
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of the fee (optional)'
    field :percentage,
          Float,
          null: true,
          description: 'The percentage of the fee (optional)'
    def percentage
      @object.id.to_s.include?('percent') ? @object.amount_in_cents : nil
    end
  end
end
