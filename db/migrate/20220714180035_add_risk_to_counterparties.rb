class AddRiskToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :risk_score, :string
    add_column :counterparties, :risk_overrider_id, :integer
    add_column :counterparties, :risk_updated_at, :datetime

    add_index :counterparties, :risk_score
  end
end
