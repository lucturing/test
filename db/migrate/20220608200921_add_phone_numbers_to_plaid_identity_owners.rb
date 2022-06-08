class AddPhoneNumbersToPlaidIdentityOwners < ActiveRecord::Migration[6.1]
  def change
    add_column :plaid_identity_owners, :phone_numbers, :string
  end
end
