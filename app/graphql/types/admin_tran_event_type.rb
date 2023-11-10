module Types
  class AdminTranEventType < BaseObject
    description 'A transaction event record'

    field :id,
          ID,
          null: true,
          description: "The transaction event's unique identifier"
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of the transaction event in cents'
    field :chargeback_type,
          String,
          null: true,
          description: 'The type of chargeback'
    field :created_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description:
            "The date the transaction event was created in Zeta's system"
    field :desc,
          String,
          null: true,
          description: 'The description of the transaction event'
    field :extended_timestamp,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'The extended timestamp of the transaction event'
    field :external_type,
          String,
          null: true,
          description: 'The type of transaction event'
    field :summary,
          String,
          null: true,
          description: 'The summary of the transaction event'
    field :type_source,
          String,
          null: true,
          description: 'The source of the transaction event'
    field :updated_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description:
            "The date the transaction event was last updated in Zeta's system"
    field :ach_id,
          String,
          null: true,
          description: 'The ID of an ACH transfer if applicable'
    field :billpay_payment_id,
          String,
          null: true,
          description: 'The ID of a billpay payment if applicable'
    field :book_id,
          String,
          null: true,
          description: 'The ID of a book transfer if applicable'
    field :check_id,
          String,
          null: true,
          description: 'The ID of a check if applicable'
    field :external_id,
          String,
          null: true,
          description: 'The ID of the transaction event in TP systems'
    field :trace_id,
          String,
          null: true,
          description:
            'The trace ID of the transaction event and related events'
    field :tran_id,
          ID,
          null: true,
          description: 'The ID of the transaction associated with the event'
    field :wire_id,
          String,
          null: true,
          description: 'The ID of a wire transfer if applicable'
  end
end
