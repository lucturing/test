module Types
  class PaycheckDisbursementSuggestionType < BaseObject
    description 'Suggested disbursements for paychecks'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :to,
          Types::Union::TransferrableSource,
          null: true,
          description: 'The target location of the suggestion'
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The suggested amount per paycheck'
  end
end
