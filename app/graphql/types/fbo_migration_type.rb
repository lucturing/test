module Types
  class FboMigrationType < BaseObject
    description 'State of user\'s progress through the account migration process.'

    class SettingsType < BaseObject
      field :goal_count, Integer, null: false
      field :bill_count, Integer, null: false
      field :has_custom_rules, Boolean, null: false
    end

    class FundsTransferType < BaseObject
      field :counterparty_count, Integer, null: false
      field :checks, [BillPaymentType], null: false
      field :ach, [TransferType], null: false #could _technically_ contain wires, but since we're only migrating Miser to FBO this won't happen
      field :transfers, [TransferType], null: false
      field :outstanding_partner_transfers, [TransferType], null: false
      field :moved_partner_transfers, [TransferType], null: false
      field :available_account_balance, Integer, null: false
      field :checks_total, Integer, null: false
      field :payments_total, Integer, null: false
      field :transfer_total, Integer, null: false
      field :bank_hold_total, Integer, null: false
      field :total, Integer, null: false
    end

    field :user, Types::UserType, null: false
    field :status, Types::Enum::FboMigrationStatus, null: false
    field :settings, SettingsType, null: false
    field :funds_transfer, FundsTransferType, null: false
    field :errors, [Types::ErrorType], null: true
  end
end
