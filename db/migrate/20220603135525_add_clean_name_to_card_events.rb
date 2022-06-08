class AddCleanNameToCardEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :card_events, :clean_name, :string
  end
end
