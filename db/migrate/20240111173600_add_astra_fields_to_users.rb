class AddAstraFieldsToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :astra_user_intent_status, :string
  end
end
