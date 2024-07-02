class AddRiskFieldsToIncomingAchDatum < ActiveRecord::Migration[7.0]
  def change
    add_column :incoming_ach_data, :risk_score, :string
    add_column :incoming_ach_data, :confidence_scores, :jsonb, null: false, default: {}
  end
end
