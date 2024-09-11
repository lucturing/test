module Types
  class CardType < BaseObject
    description 'A debit card record'

    field :id, ID, null: true
    field :account, Types::AccountType, null: true
    field :account_id, ID, null: true
    field :activated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :bank_client, String, null: true
    field :card_product_id, ID, null: true
    field :color,
          String,
          null: true,
          description:
            'The background color of the card to display. Hexcode without the prefixed #',
          method: :primary_color
    field :secondary_color,
          String,
          null: true,
          description:
            'The secondary matching color of the card. Hexcode without the prefixed #'
    field :icon_top_color,
          String,
          null: true,
          description: 'The Heart icon top color. Hex without the #'
    field :icon_bottom_color,
          String,
          null: true,
          description: 'The Heart icon bottom color. Hex without the #'
    field :created_at, GraphQL::Types::ISO8601Date, null: true
    field :estimated_arrives_on, GraphQL::Types::ISO8601Date, null: true
    field :last_four, String, null: true
    field :last_transaction_at, GraphQL::Types::ISO8601DateTime, null: true
    field :modality, String, null: true
    field :template, Types::Enum::CardTemplateType, null: true
    field :name, String, null: true
    field :pin_is_set, Boolean, null: true
    field :position, Integer, null: true
    field :shipping_status, String, null: true
    field :arrival_range_start, GraphQL::Types::ISO8601Date, null: true
    def arrival_range_start
      object.estimated_arrival_range.first
    end
    field :arrival_range_end, GraphQL::Types::ISO8601Date, null: true
    def arrival_range_end
      object.estimated_arrival_range.last
    end
    field :status, String, null: true
    field :terminated_at, GraphQL::Types::ISO8601Date, null: true
    field :termination_reason, String, null: true
    field :tp_id, String, null: true
    field :user, Types::UserType, null: true
    field :companion, Types::CompanionType, null: true
    field :is_companion,
          Boolean,
          null: true,
          description: 'If the card is a companion card'
    def is_companion
      @object.companion_id.present?
    end

    field :replacement_requested_at, GraphQL::Types::ISO8601DateTime, null: true
    field :rules,
          [Types::RuleType],
          null: true,
          description: 'Rules setup for this card'
    def rules
      @object.rules.active
    end

    field :utilization,
          Types::CardUtilizationType,
          null: true,
          description:
            'Utilization details of the cards spend velocity vs its limiits'
    field :max_limit_in_cents, Integer, null: true

    field :cardholder_name,
          String,
          null: true,
          description: 'The name of the card holder'
    field :pan, String, null: true,
                        description: '[DEPRECATED] The PAN of the card (number)'
    def pan
      current_user&.id == @object.user_id ? @object.pan : nil
    end
    field :cvv, String, null: true,
                        description: '[DEPRECATED] The card verification code'
    def cvv
      current_user&.id == @object.user_id ? @object.cvv : nil
    end
    field :expiration,
          String,
          null: true,
          description: 'The card expiration date in MMYY format'
    def expiration
      current_user&.id == @object.user_id ? @object.expiration : nil
    end

    field :add_to_wallet_enabled, Boolean, null: true
    def add_to_wallet_enabled
      true
    end

    field :limit_restrictions, [Types::LimitRestrictionType], null: true
    field :digital_wallet_tokens, [Types::DigitalWalletTokenType], null: true
    def digital_wallet_tokens
      @object.digital_wallet_tokens.active.ui_visible.or(
        @object.digital_wallet_tokens.suspended.ui_visible
      )
    end
  end
end
