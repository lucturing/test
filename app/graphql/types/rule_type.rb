module Types
  class RuleType < BaseObject
    field :id, ID, null: true
    field :account_ids,
          [ID],
          null: true,
          description: 'IDs of the accounts this rule affects'
    field :accounts,
          [Types::AccountType],
          null: true,
          description: 'The accounts this rule affects'
    field :created_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'When the rule was created'
    field :creator,
          Types::UserType,
          null: true,
          description: 'The creator of the rule'
    field :deactivated_at,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'When the rule was deactivated',
          method: :deleted_at
    field :effect,
          Types::RuleEffectType,
          null: true,
          description: 'The effects this rule has'
    field :name_criteria,
          String,
          null: true,
          description: 'The naming of transactions this rule applies to'
    field :name_match_type,
          String,
          null: true,
          description:
            'The type of heuristic the name criteria is compared with'
    field :rule_type,
          Types::Enum::RuleType,
          null: true,
          description: 'The type of rule this is'
    field :source,
          Types::Union::RuleSourceType,
          null: true,
          description: 'The origination source of this rule, e.g. a transaction'
    field :updated_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'When this rule was last updated'
  end
end
