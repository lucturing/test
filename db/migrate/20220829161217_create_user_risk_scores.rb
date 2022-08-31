class CreateUserRiskScores < ActiveRecord::Migration[6.1]
  def change
    create_table :user_risk_scores do |t|
      t.integer :user_id, null: false
      t.integer :phone_number_score, null: false, default: 0
      t.integer :id_analytics_score, null: false, default: 0
      t.integer :socure_30_score, null: false, default: 0
      t.integer :reason_code_score, null: false, default: 0
      t.integer :sardine_user_score, null: false, default: 0
      t.integer :dispute_count, null: false, default: 0
      t.string :account_age_group, null: false, default: 'high'
      t.integer :total, null: false, default: 0
      t.jsonb :raw, null: false, default: {}

      t.timestamps
    end

    add_index :user_risk_scores, :user_id
  end
end
