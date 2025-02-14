module Types
  class AutomationDisbursementSuggestionType < BaseObject
    description 'Suggested disbursements for automation'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :to,
          Types::Union::TransferrableSource,
          null: true,
          description: 'The target location of the suggestion'
    field :to_id,
          ID,
          null: true,
          description: 'The ID of the target location of the suggestion'
    def to_id
      object.to.id
    end
    field :to_type,
          String,
          null: true,
          description: 'The type of the target location of the suggestion'
    def to_type
      object.to.class.name
    end
    field :total_needed_in_cents,
          Integer,
          null: true,
          description:
            'The total amount needed to reach the goal for this frequency provided'
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The suggested amount per automation'
    field :other_contribution_amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of other contributions to this to object'
    field :priority,
          Integer,
          null: true,
          description: 'The execution priority order of this suggestion'
    field :total_other_contribution_over_time,
          Integer,
          null: true,
          description:
            'The total amount of other contributions to this object in its lifecycle - primarily applies to Goals with target dates'
    field :paycheck_instance_count,
          Float,
          null: true,
          description:
            'DEPRECATED - how many automation instances are in the range - primarily for goals. NOTE: this must support decimal places',
          method: :automation_instance_count
    field :automation_instance_count,
          Float,
          null: true,
          description:
            'how many automation instances are in the range - primarily for goals. NOTE: this must support decimal places'
  end
end
