module Types
  class ExternalAccountType < BaseObject
    description 'An external account record'

    field :id, ID, null: true
    field :account_type, String, null: true
    field :apr_percentage_x_100, Integer, null: true
    field :apr_type, String, null: true
    field :balance_in_cents, Integer, null: true
    field :balance_in_cents_subject_to_apr, Integer, null: true
    field :interest_charge_amount_in_cents, Integer, null: true
    field :is_overdue, Boolean, null: true
    field :last_data_update_at, String, null: true
    def last_date_update_at
      @object.last_data_update_at&.iso8601
    end
    field :last_payment_amount_in_cents, Integer, null: true
    field :last_payment_date, String, null: true
    def last_payment_date
      @object.last_payment_date&.iso8601
    end
    field :last_statement_balance_in_cents, Integer, null: true
    field :last_statement_issue_date, String, null: true
    def last_statement_issue_date
      @object.last_statement_issue_date&.iso8601
    end
    field :linked, Boolean, null: true
    field :can_be_relinked, Boolean, null: true
    field :mask, String, null: true
    field :minimum_payment_amount_in_cents, Integer, null: true
    field :name, String, null: true
    field :next_payment_due_date, String, null: true
    def next_payment_due_date
      @object.next_payment_due_date&.iso8601
    end
    field :creator, Types::UserType, null: true
    field :institution_name, String, null: true
    def institution_name
      @object.plaid_institution_name || 'My Account'
    end

    field :logo_base64, String, null: true
    field :brand_color, String, null: true
  end
end
