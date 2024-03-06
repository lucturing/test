class AddAstraUserIntentIdToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :astra_user_intent_id, :string
  end
end
