module Types
  class BillReserveType < BaseObject
    description 'A bill reserve subaccount record'

    field :id, ID, null: true

    field :account_id, ID, null: true
    field :account, Types::AccountType, null: true
    field :archived_at, GraphQL::Types::ISO8601DateTime, null: true
    field :archiver, Types::UserType, null: true
    field :balance_in_cents_at_close, Integer, null: true
    field :balance_in_cents, Integer, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :creator, Types::UserType, null: true
    field :emoji, String, null: true
    field :ledger_items, [Types::LedgerItemType], null: true
    field :nickname, String, null: true
    field :purpose, String, null: true
    field :soft_archived_at, GraphQL::Types::ISO8601DateTime, null: true
    field :team, Types::TeamType, null: true
    field :bill, Types::BillType, null: true
    field :billId, ID, null: true

    field :incoming_recurring_transfers,
          [Types::RecurringTransferType],
          null: true
    field :incoming_automations,
          [Types::AutomationType],
          null: true
    field :transferrable_type, String, null: true
    def transferrable_type
      'BillReserve'
    end
  end
end
