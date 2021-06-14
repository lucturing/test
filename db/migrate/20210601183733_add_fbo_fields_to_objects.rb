class AddFboFieldsToObjects < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :bank_client, :string, null: false, default: 'miser'
    add_column :accounts,
               :product_code,
               :string,
               null: false, default: 'personal_checking'
    add_column :account_applications,
               :bank_client,
               :string,
               null: false, default: 'miser'

    add_column :cards, :bank_client, :string, null: false, default: 'miser'
  end
end
