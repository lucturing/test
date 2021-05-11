module Types
  class RuleEffectType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :affected_field, String, null: true
    def affected_field
      @object.keys.first.to_s
    end

    field :result, String, null: true
    def result
      @object.values.first.to_s
    end
  end
end
