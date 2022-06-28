module Types
  class RuleEffectType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :affected_field,
          String,
          null: true,
          description: 'The data field on the transaction that will be affected'
    def affected_field
      @object.keys.first.to_s
    end

    field :result,
          String,
          null: true,
          description:
            'The value the data field on the transaction will be set to'
    def result
      @object.values.first.to_s
    end

    field :result_object,
          Types::Union::RuleEffectObjectType,
          null: true,
          description: 'The object the result refers to - union type.'

    def result_object
      field = @object.keys[0]
      id = @object.values[0]

      if field == 'bill_id'
        ::Bill.find_by(id: id)
      elsif field == 'category_id'
        ::Category.find_by(id: id)
      elsif field == 'goal_id'
        ::Goal.find_by(id: id)
      elsif field == 'subaccount_id'
        ::Subaccount.find_by(id: id)
      else
        nil
      end
    end
  end
end
