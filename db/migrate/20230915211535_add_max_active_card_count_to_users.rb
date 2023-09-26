class AddMaxActiveCardCountToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :active_card_limit_override, :integer
  end
end
