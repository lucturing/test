module Types
  class AccountBalancesType < BaseObject
    description 'The balance segments of an account'
    field :id, ID, null: true
    field :total_current_balance,
          Integer,
          null: true,
          description: 'True current balance from banking provider'
    field :total_balance,
          Integer,
          null: true,
          description: 'True available balance from banking provider'
    field :savings_balance,
          Integer,
          null: true,
          description: 'Total amount of funds allocated to goals'
    field :checking_balance,
          Integer,
          null: true,
          description:
            'Available to Spend + Bill Reserve: True available balance minus funds allocated to goals'
    field :available_checking_balance,
          Integer,
          null: true,
          description:
            'Available to Spend: True available balance minus funds allocated to goals or reserved for bills'
    field :bill_reserve_target_balance,
          Integer,
          null: true,
          description:
            'Total amount user will need to pay upcoming bills in their 14 or 30 day window'
    field :bill_reserve_balance,
          Integer,
          null: true,
          description: 'Funds allocated toward bill reserve target'
    field :bill_reserve_underfunded,
          Boolean,
          null: true,
          description:
            'True if user is predicted not to have enough funds to pay upcoming bills'
    field :smart_reserve_target,
          Integer,
          null: true,
          description:
            'Total amount user will need to pay upcoming "smart" bills in their window'
    field :smart_reserve_balance,
          Integer,
          null: true,
          description: 'Funds allocated toward "smart" bill reserve target'
    field :manual_reserve_target,
          Integer,
          null: true,
          description:
            'Total amount user will need to pay upcoming "flex" bills in their window'
    field :manual_reserve_balance,
          Integer,
          null: true,
          description: 'Funds allocated toward "flex" bill reserve target'
    field :last_updated_at, String, null: true

    def last_updated_at
      @object.last_updated_at&.iso8601
    end
  end
end
