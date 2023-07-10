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
    field :total_needed_in_cents,
          Integer,
          null: true,
          description:
            'The total amount needed to reach the goal for this frequency provided'
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The suggested amount per paycheck'
    field :other_contribution_amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of other contributions to this to object'
    field :total_other_contribution_over_time,
          Integer,
          null: true,
          description:
            'The total amount of other contributions to this object in its lifecycle - primarily applies to Goals with target dates'
    field :paycheck_instance_count,
          Float,
          null: true,
          description:
            'how many paycheck instances are in the range - primarily for goals. NOTE: this must support decimal places'
  end
end
