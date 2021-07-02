class ChangeLastFourOnCardsToString < ActiveRecord::Migration[6.1]
  def change
    change_column :cards, :last_four, :string, null: false
  end
end
