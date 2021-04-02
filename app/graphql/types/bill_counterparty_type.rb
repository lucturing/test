module Types
  class BillCounterpartyType < BaseObject
    description 'A Counterparty for BillPay'

    field :id, ID, null: true
    field :deleted_at, GraphQL::Types::ISO8601DateTime, null: true

    field :email, String, null: true

    field :external_account_id,
          String,
          null: true,
          description:
            'An arbitrary string of identitying info, e.g. your biller account number'

    field :name, String, null: true
    field :street_address_1, String, null: true
    field :street_address_2, String, null: true
    field :city, String, null: true
    field :state, String, null: true
    field :zipcode, String, null: true
    field :account, Types::AccountType, null: true
    field :tp_id,
          String,
          null: true,
          description:
            'The id of the registered entity in TreasuryPrime - if present, it can receive payments'
    field :payment_method,
          String,
          null: true,
          description: 'How the counterparty is paid - via check or ach'
    field :requested_payment_method,
          String,
          null: true,
          description:
            'The payment method requested from the client using for control logic. Has no affect on anything in the billing system.'
  end
end
